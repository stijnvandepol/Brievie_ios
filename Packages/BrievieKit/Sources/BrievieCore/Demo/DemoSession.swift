import Foundation

/// Everything the demo runs on, made together: an in-memory pairing (never the Keychain), the demo's servers, an
/// upload queue that keeps nothing, and its own `AppModel`. The paired app runs on these unchanged. Leaving the
/// demo (the banner's button, or "Ontkoppelen" in Settings) forgets all of it.
@MainActor
public final class DemoSession {
    /// The address the demo's connection carries. Reserved (`.invalid`, RFC 6761): it never resolves, and nothing
    /// ever asks it anything.
    static let address = URL(string: "https://demo.brievie.invalid") ?? URL(fileURLWithPath: "/")

    public let connection: ServerConnection
    public let store: ConnectionStore
    public let server: DemoBrievieServer
    public let documents: DemoDocumentServer
    public let uploads: DemoUploadQueue
    public let unpairing: Unpairing
    /// The demo's own model: ready from the start, never locked, and unpaired once the user leaves.
    public let appModel: AppModel

    /// - Throws: only when the in-memory store fails, which it does not.
    public init(now: Date = Date(), timeZone: TimeZone = .current) throws {
        let connection = ServerConnection(
            urls: [Self.address], caCertificateDER: nil, deviceID: UUID(), userName: DemoStrings.personMe
        )
        let store = ConnectionStore(secrets: InMemorySecretStore())
        // Not a secret: the demo server accepts any token, and this one lives in memory only.
        try store.save(connection, token: "demo")
        let server = DemoBrievieServer()
        let uploads = DemoUploadQueue()
        let model = AppModel(
            store: store, authenticator: DemoAuthenticator(), launchFlag: InMemoryLaunchFlag(hasLaunchedBefore: true),
            isProtectedDataAvailable: { true }
        )
        model.didPair(connection)
        self.connection = connection
        self.store = store
        self.server = server
        self.documents = DemoDocumentServer(now: now, timeZone: timeZone)
        self.uploads = uploads
        unpairing = Unpairing(server: server, uploads: uploads)
        appModel = model
    }
}

/// The demo has nothing to protect and never locks: it says "yes" without a prompt.
struct DemoAuthenticator: DeviceAuthenticator {
    func availability() -> AuthenticationAvailability { .available }
    func authenticate(reason: String) async -> Bool { true }
}
