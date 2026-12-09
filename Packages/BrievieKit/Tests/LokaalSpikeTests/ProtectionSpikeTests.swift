// THROWAWAY: see SpikeSupport.swift.
import Foundation
import SwiftData
import Testing

@Suite(.enabled(if: spikeEnabled, "Set LOKAAL_SPIKE=1"), .serialized)
struct ProtectionSpikeTests {
    private func protection(of url: URL) -> String {
        let attributes = try? FileManager.default.attributesOfItem(atPath: url.path(percentEncoded: false))
        guard let value = attributes?[.protectionKey] as? FileProtectionType else { return "nil (no protectionKey)" }
        return value.rawValue
    }

    /// Does a SwiftData store (and its -wal/-shm) inherit the `complete` class of its directory?
    @Test func storeFilesInheritTheDirectoryProtection() throws {
        let root = FileManager.default.temporaryDirectory
            .appending(path: "lokaal-spike-\(UUID().uuidString)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: root) }
        try FileManager.default.createDirectory(
            at: root, withIntermediateDirectories: true, attributes: [.protectionKey: FileProtectionType.complete]
        )
        let storeURL = root.appending(path: "Letters.store")
        let configuration = ModelConfiguration(url: storeURL)
        let container = try ModelContainer(for: SpikeLetter.self, configurations: configuration)
        let context = ModelContext(container)
        for index in 0..<50 {
            context.insert(SpikeLetter(id: UUID(), title: "Brief \(index)", sender: "Test", text: "Tekst \(index)"))
        }
        try context.save()

        spikeLog("protection: directory = \(protection(of: root))")
        let names = (try? FileManager.default.contentsOfDirectory(atPath: root.path(percentEncoded: false))) ?? []
        spikeLog("protection: files in the directory = \(names.sorted())")
        let suffixes = ["", "-wal", "-shm"]
        for suffix in suffixes {
            let url = root.appending(path: "Letters.store\(suffix)")
            let exists = FileManager.default.fileExists(atPath: url.path(percentEncoded: false))
            spikeLog("protection: Letters.store\(suffix) exists=\(exists) class=\(exists ? protection(of: url) : "-")")
        }

        // What the spec's fallback would do: set the class on every file after the open, then read it back.
        for name in names {
            let url = root.appending(path: name)
            try? FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.complete], ofItemAtPath: url.path(percentEncoded: false)
            )
            spikeLog("protection: after setAttributes \(name) class=\(protection(of: url))")
        }
        spikeLog("protection: note = the simulator does not enforce Data Protection; only a device run is conclusive")
    }
}
