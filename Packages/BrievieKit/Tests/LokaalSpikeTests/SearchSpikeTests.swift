// THROWAWAY: see SpikeSupport.swift.
import Foundation
import SQLite3
import SwiftData
import Testing

@Suite(.enabled(if: spikeEnabled, "Set LOKAAL_SPIKE=1"), .serialized)
struct SearchSpikeTests {
    private let runs = 10

    private func median(_ values: [Double]) -> Double {
        let sorted = values.sorted()
        return sorted[sorted.count / 2]
    }

    private func milliseconds(_ duration: Duration) -> Double {
        let parts = duration.components
        return Double(parts.seconds) * 1000 + Double(parts.attoseconds) / 1e15
    }

    private func report(_ name: String, hits: Int, times: [Double]) {
        let sorted = times.sorted()
        spikeLog(
            "search: \(name) hits=\(hits) median=\(String(format: "%.1f", median(times))) ms "
                + "min=\(String(format: "%.1f", sorted[0])) max=\(String(format: "%.1f", sorted[sorted.count - 1])) ms "
                + "(\(times.count) runs)"
        )
    }

    private func time(_ name: String, _ work: () throws -> Int) rethrows {
        var times: [Double] = []
        var hits = 0
        let clock = ContinuousClock()
        for _ in 0..<runs {
            let elapsed = try clock.measure { hits = try work() }
            times.append(milliseconds(elapsed))
        }
        report(name, hits: hits, times: times)
    }

    private func fillStore(in root: URL) throws -> ModelContainer {
        let container = try ModelContainer(
            for: SpikeLetter.self, configurations: ModelConfiguration(url: root.appending(path: "Letters.store"))
        )
        let texts = SpikeCorpus.texts()
        let insertTime = try ContinuousClock().measure {
            let context = ModelContext(container)
            context.autosaveEnabled = false
            for (index, text) in texts.enumerated() {
                context.insert(SpikeLetter(id: UUID(), title: "Brief \(index)", sender: "Afzender", text: text))
                if index % 500 == 499 { try context.save() }
            }
            try context.save()
        }
        spikeLog(
            "search: inserted \(texts.count) letters of \(texts[0].count) characters in "
                + "\(String(format: "%.0f", milliseconds(insertTime))) ms"
        )
        return container
    }

    @Test func predicateSearchOver10000Letters() throws {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "lokaal-spike-search-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: root) }
        let container = try fillStore(in: root)

        let typicalOne = SpikeCorpus.word(7)
        let typicalTwo = SpikeCorpus.word(1234)
        let rareOne = SpikeCorpus.rareWordOne
        let rareTwo = SpikeCorpus.rareWordTwo
        let absent = "qqqqq"

        // Typical: two ordinary words, a few hundred letters match. Objects are fully materialised.
        try time("predicate two common words, full objects") {
            let context = ModelContext(container)
            let descriptor = FetchDescriptor<SpikeLetter>(predicate: #Predicate {
                $0.trashedAt == nil && $0.searchText.contains(typicalOne) && $0.searchText.contains(typicalTwo)
            })
            return try context.fetch(descriptor).count
        }
        // The same, fetching only the columns a list row needs.
        try time("predicate two common words, list columns only") {
            let context = ModelContext(container)
            var descriptor = FetchDescriptor<SpikeLetter>(predicate: #Predicate {
                $0.trashedAt == nil && $0.searchText.contains(typicalOne) && $0.searchText.contains(typicalTwo)
            })
            descriptor.propertiesToFetch = [\.id, \.title, \.sender, \.createdAt]
            return try context.fetch(descriptor).count
        }
        try time("predicate two rare words (50 letters), full objects") {
            let context = ModelContext(container)
            let descriptor = FetchDescriptor<SpikeLetter>(predicate: #Predicate {
                $0.trashedAt == nil && $0.searchText.contains(rareOne) && $0.searchText.contains(rareTwo)
            })
            return try context.fetch(descriptor).count
        }
        try time("predicate no match (worst case for a scan)") {
            let context = ModelContext(container)
            let descriptor = FetchDescriptor<SpikeLetter>(predicate: #Predicate {
                $0.trashedAt == nil && $0.searchText.contains(absent) && $0.searchText.contains(typicalTwo)
            })
            return try context.fetch(descriptor).count
        }
        try time("predicate one common word, full objects") {
            let context = ModelContext(container)
            let descriptor = FetchDescriptor<SpikeLetter>(predicate: #Predicate {
                $0.trashedAt == nil && $0.searchText.contains(typicalOne)
            })
            return try context.fetch(descriptor).count
        }
    }

    @Test func fts5IsAvailableInTheSystemSQLite() throws {
        spikeLog("fts5: sqlite version = \(String(cString: sqlite3_libversion()))")
        spikeLog("fts5: sqlite3_compileoption_used(ENABLE_FTS5) = \(sqlite3_compileoption_used("ENABLE_FTS5"))")

        var database: OpaquePointer?
        guard sqlite3_open(":memory:", &database) == SQLITE_OK else {
            spikeLog("fts5: could not open an in-memory database")
            return
        }
        defer { sqlite3_close(database) }

        func run(_ sql: String) -> Bool {
            var message: UnsafeMutablePointer<CChar>?
            let code = sqlite3_exec(database, sql, nil, nil, &message)
            if code != SQLITE_OK {
                spikeLog("fts5: `\(sql.prefix(40))` failed: \(message.map { String(cString: $0) } ?? "code \(code)")")
                sqlite3_free(message)
            }
            return code == SQLITE_OK
        }

        let created = run("CREATE VIRTUAL TABLE letters USING fts5(body, tokenize = 'unicode61 remove_diacritics 2')")
        spikeLog("fts5: CREATE VIRTUAL TABLE ... USING fts5 works = \(created)")
        guard created else { return }

        // The alternative's speed on the same corpus, so the choice rests on two numbers.
        let texts = SpikeCorpus.texts()
        _ = run("BEGIN")
        var statement: OpaquePointer?
        sqlite3_prepare_v2(database, "INSERT INTO letters(body) VALUES (?)", -1, &statement, nil)
        for text in texts {
            sqlite3_bind_text(statement, 1, text, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
            sqlite3_step(statement)
            sqlite3_reset(statement)
        }
        sqlite3_finalize(statement)
        _ = run("COMMIT")

        let one = SpikeCorpus.word(7)
        let two = SpikeCorpus.word(1234)
        var hits = 0
        var times: [Double] = []
        let clock = ContinuousClock()
        for _ in 0..<runs {
            let elapsed = clock.measure {
                var query: OpaquePointer?
                sqlite3_prepare_v2(
                    database, "SELECT rowid FROM letters WHERE letters MATCH '\(one) \(two)'", -1, &query, nil
                )
                hits = 0
                while sqlite3_step(query) == SQLITE_ROW { hits += 1 }
                sqlite3_finalize(query)
            }
            times.append(milliseconds(elapsed))
        }
        report("fts5 MATCH two common words (in-memory index)", hits: hits, times: times)
    }
}
