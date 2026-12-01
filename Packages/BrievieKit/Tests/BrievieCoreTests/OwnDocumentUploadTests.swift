@testable import BrievieCore
import BrievieScan
import Foundation
import Testing

/// "Dit document bewaren": an own document's upload carries `kind = document` and its fields; a letter's upload
/// stays exactly as before (an older server reads it unchanged).
@Suite struct OwnDocumentUploadTests {
    private let clientID = UUID()
    private let boundary = "brievie-test-boundary"
    private let person = UUID()
    private let label = UUID()

    private func metadata(_ document: OwnDocumentUpload?) throws -> [String: Any] {
        let file = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).multipart")
        defer { try? FileManager.default.removeItem(at: file) }
        _ = try MultipartBodyWriter.write(
            clientID: clientID, pages: [ScannedPage(jpeg: Data([0xFF, 0xD8, 0xFF]), text: "Paspoort")],
            document: document, boundary: boundary, maxTextCharacters: 20_000, to: file
        )
        let parts = MultipartParser.parts(of: try Data(contentsOf: file), boundary: boundary)
        return try #require(JSONSerialization.jsonObject(with: parts[0].body) as? [String: Any])
    }

    @Test func anOwnDocumentSendsItsFields() throws {
        let document = OwnDocumentUpload(
            title: "Paspoort", documentType: "identity", documentDate: CalendarDate(year: 2026, month: 12, day: 1),
            personIDs: [person], labelIDs: [label], expiresOn: CalendarDate(year: 2031, month: 3, day: 12),
            remindDays: 90, retainUntil: CalendarDate(year: 2035, month: 1, day: 1), isPrivate: true
        )

        let object = try metadata(document)

        #expect(object["kind"] as? String == "document")
        #expect(object["title"] as? String == "Paspoort")
        #expect(object["document_type"] as? String == "identity")
        #expect(object["document_date"] as? String == "2026-12-01")
        #expect(object["person_ids"] as? [String] == [person.uuidString.lowercased()])
        #expect(object["label_ids"] as? [String] == [label.uuidString.lowercased()])
        #expect(object["expires_on"] as? String == "2031-03-12")
        #expect(object["remind_days"] as? Int == 90)
        #expect(object["retain_until"] as? String == "2035-01-01")
        #expect(object["private"] as? Bool == true)
        #expect(object["client_id"] as? String == clientID.uuidString.lowercased())
    }

    @Test func aLetterSendsOnlyWhatItAlwaysSent() throws {
        let object = try metadata(nil)

        #expect(Set(object.keys) == ["client_id", "pages"])
    }

    @Test func aQueueWithoutOwnDocumentsNeverSendsOneAsALetter() async throws {
        let queue = LetterOnlyQueue()
        let document = OwnDocumentUpload(
            title: "Polis", documentType: "policy", documentDate: nil, personIDs: [], isPrivate: false
        )

        await #expect(throws: UploadQueueError.writeFailed) {
            try await queue.enqueue(pages: [], workspaceID: UUID(), document: document)
        }
        #expect(await queue.count == 0) // swiftlint:disable:this empty_count
    }

    @Test func theStoreWritesTheDocumentIntoTheBody() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: "uploads-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = UploadQueueStore(directory: directory)
        let document = OwnDocumentUpload(
            title: "Diploma", documentType: "diploma", documentDate: nil, personIDs: [], isPrivate: false
        )

        let item = try await store.enqueue(
            pages: [ScannedPage(jpeg: Data([0xFF, 0xD8, 0xFF]), text: "")], workspaceID: UUID(), deviceID: UUID(),
            document: document
        )

        let body = try Data(contentsOf: directory.appending(path: item.id.uuidString).appending(path: "body.multipart"))
        let parts = MultipartParser.parts(of: body, boundary: item.boundary)
        let object = try #require(JSONSerialization.jsonObject(with: parts[0].body) as? [String: Any])
        #expect(object["kind"] as? String == "document")
        #expect(object["title"] as? String == "Diploma")
        #expect(object["client_id"] as? String == item.id.uuidString.lowercased())
    }
}

/// A queue that only knows letters, as the test queues of other suites.
private actor LetterOnlyQueue: UploadQueue {
    var count = 0

    func enqueue(pages: [ScannedPage], workspaceID: UUID) async throws(UploadQueueError) -> UploadItem {
        count += 1
        throw .noPages
    }

    func items() async -> [UploadItem] { [] }
    func retry(_ id: UUID) async {}
    func delete(_ id: UUID) async {}
    func removeAll() async throws {}
    func progressUpdates() async -> AsyncStream<[UUID: Double]> { AsyncStream { $0.finish() } }
    func takeRemovedUnreadableCount() async -> Int { 0 }
}
