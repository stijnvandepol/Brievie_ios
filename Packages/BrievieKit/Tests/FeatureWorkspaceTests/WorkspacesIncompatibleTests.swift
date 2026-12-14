@testable import BrievieCore
@testable import FeatureWorkspace
import Foundation
import Testing

/// A server whose answer this app version cannot read (another API generation) says so, in plain words, instead of
/// "Er ging iets mis": only an update helps, and a retry will not.
@MainActor
@Suite struct WorkspacesIncompatibleTests {
    private func load(throwing error: ServerError) async throws -> WorkspacesModel.State {
        let url = try #require(URL(string: "https://brievie.local"))
        let connection = ServerConnection(urls: [url], caCertificateDER: nil, deviceID: UUID(), userName: "Beheerder")
        let store = ConnectionStore(secrets: InMemorySecretStore())
        try store.save(connection, token: "device-token")
        let appModel = AppModel(
            store: store, authenticator: NoAuthentication(), launchFlag: InMemoryLaunchFlag(hasLaunchedBefore: true),
            isProtectedDataAvailable: { true }
        )
        appModel.didPair(connection)
        let server = WorkspaceServer()
        server.answer = { _ in throw error }
        let model = WorkspacesModel(
            connection: connection, store: store, server: server, appModel: appModel,
            unpairing: Unpairing(server: server, uploads: ScriptedUploadQueue(count: 0))
        )

        await model.load()

        #expect(appModel.state == .ready(connection), "An unreadable answer never ends the pairing")
        return model.state
    }

    @Test func anUnreadableAnswerSaysTheVersionsDoNotMatch() async throws {
        #expect(try await load(throwing: .incompatible) == .failed(message: WorkspaceStrings.incompatible))
    }

    @Test func aMissingPathSaysTheVersionsDoNotMatch() async throws {
        #expect(try await load(throwing: .other("http_404")) == .failed(message: WorkspaceStrings.incompatible))
    }

    @Test func anOtherFailureStaysGeneric() async throws {
        #expect(try await load(throwing: .other("http_500")) == .failed(message: WorkspaceStrings.generic))
    }
}
