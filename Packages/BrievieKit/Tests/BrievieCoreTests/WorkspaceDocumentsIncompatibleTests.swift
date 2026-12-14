@testable import BrievieCore
import Foundation
import Testing

/// A server that answers in a way this app version cannot read is its own failure, not the generic one: the user
/// can only update the app or the server.
@Suite struct WorkspaceDocumentsIncompatibleTests {
    private let store = ConnectionStore(secrets: InMemorySecretStore())
    private let server = FakeDocumentServer { _, id in DocumentFixtures.detail(id: id) }
    private let connection = ServerConnection(
        urls: [URL(string: "https://brievie.local") ?? URL(fileURLWithPath: "/")], caCertificateDER: nil,
        deviceID: UUID(), userName: "Stijn"
    )

    private func documents() throws -> WorkspaceDocuments {
        try store.save(connection, token: "tok")
        return WorkspaceDocuments(workspaceID: UUID(), connection: connection, store: store, server: server)
    }

    @Test func anUnreadableAnswerIsIncompatibleAndStopsAtTheFirstAddress() async throws {
        server.onList { _ in throw ServerError.incompatible }

        await #expect(throws: DocumentsError.incompatible) { try await documents().list() }
        #expect(server.calls.count == 1)
    }

    @Test func aMissingPathStaysNotSupported() async throws {
        server.onList { _ in throw ServerError.other("http_404") }

        await #expect(throws: DocumentsError.notSupported) { try await documents().list() }
    }
}
