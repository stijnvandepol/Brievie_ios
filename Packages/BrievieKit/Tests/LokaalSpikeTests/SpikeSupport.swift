// THROWAWAY: the Lokaal L0 spike (docs/superpowers/plans/2026-12-09-brievie-lokaal.md, Task 1).
// Measures, never asserts a product behaviour. Delete this whole target once the numbers are in DECISIONS.
import Foundation
import SwiftData

/// The spike runs only when asked (`LOKAAL_SPIKE=1`; for the simulator `TEST_RUNNER_LOKAAL_SPIKE=1`),
/// so the regular `make test` and `make coverage` stay fast.
let spikeEnabled = ProcessInfo.processInfo.environment["LOKAAL_SPIKE"] == "1"

#if os(macOS)
let spikePlatform = "macos"
#elseif targetEnvironment(simulator)
let spikePlatform = "ios-simulator"
#else
let spikePlatform = "ios-device"
#endif

/// Writes a result line to stdout and to /tmp/lokaal-spike-<platform>.txt (a simulator process shares the host's /tmp).
func spikeLog(_ line: String) {
    let text = "LOKAAL-SPIKE [\(spikePlatform)] \(line)"
    print(text)
    let path = "/tmp/lokaal-spike-\(spikePlatform).txt"
    guard let data = (text + "\n").data(using: .utf8) else { return }
    if let handle = FileHandle(forWritingAtPath: path) {
        defer { try? handle.close() }
        _ = try? handle.seekToEnd()
        try? handle.write(contentsOf: data)
    } else {
        try? data.write(to: URL(fileURLWithPath: path))
    }
}

@Model
final class SpikeLetter {
    var id: UUID
    var title: String
    var sender: String
    var text: String
    var searchText: String
    var createdAt: Date
    var trashedAt: Date?

    init(id: UUID, title: String, sender: String, text: String) {
        self.id = id
        self.title = title
        self.sender = sender
        self.text = text
        self.searchText = text
        self.createdAt = Date()
    }
}

/// Deterministic generator, so every run measures the same data.
struct SpikeRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state >> 33
    }
}

enum SpikeCorpus {
    static let vocabularySize = 2000
    static let letterCount = 10_000
    static let lettersWithRarePair = 50
    static let rareWordOne = "zzzzx"
    static let rareWordTwo = "zzzzy"

    /// Fixed-length words (5 letters) between spaces, so one word is never a substring of another.
    static func word(_ index: Int) -> String {
        var value = index
        var letters: [Character] = []
        for _ in 0..<5 {
            let scalar = Unicode.Scalar(UInt8(97 + value % 25))
            letters.append(Character(scalar))
            value /= 25
        }
        return String(letters)
    }

    /// 3,000 characters: 500 words of 5 letters and a space.
    static func letterText(random: inout SpikeRandom, withRarePair: Bool) -> String {
        var words: [String] = []
        words.reserveCapacity(500)
        for _ in 0..<500 {
            words.append(word(Int(random.next() % UInt64(vocabularySize))))
        }
        if withRarePair {
            words[10] = rareWordOne
            words[300] = rareWordTwo
        }
        return words.joined(separator: " ")
    }

    static func texts() -> [String] {
        var random = SpikeRandom(seed: 42)
        return (0..<letterCount).map { index in
            letterText(random: &random, withRarePair: index % (letterCount / lettersWithRarePair) == 0)
        }
    }
}
