import Foundation

/// The server seam of the demo: it knows one workspace, lets the member in as an admin, and refuses everything that
/// would need a real server (pairing, certificates). It never opens a connection.
public struct DemoBrievieServer: BrievieServer {
    public init() {}

    public func health(at url: URL, trust: ServerTrust) async throws -> String { "1.0.0" }

    public func caCertificatePEM(at url: URL) async throws -> String {
        throw ServerError.other("demo")
    }

    public func pair(at url: URL, trust: ServerTrust, code: String, deviceName: String) async throws -> PairedDevice {
        throw ServerError.other("demo")
    }

    public func workspaces(at url: URL, trust: ServerTrust, token: String) async throws -> [WorkspaceSummary] {
        [WorkspaceSummary(id: DemoDataset.workspaceID, name: DemoStrings.workspaceName, kind: .home, role: .admin)]
    }

    /// Leaving the demo "disconnects" nothing: there is no device on any server.
    public func revokeDevice(_ deviceID: UUID, at url: URL, trust: ServerTrust, token: String) async throws {}
}
