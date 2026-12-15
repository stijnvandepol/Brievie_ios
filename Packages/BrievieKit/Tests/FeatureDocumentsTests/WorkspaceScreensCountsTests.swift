import BrievieCore
@testable import FeatureDocuments
import Foundation
import Testing

/// The tab badges follow what the member does: a task ticked or a letter confirmed counts the menu again.
@MainActor
@Suite struct WorkspaceScreensCountsTests {
    private static let url = URL(string: "https://brievie.local") ?? URL(fileURLWithPath: "/")

    private let server = FakeDocumentServer { _, id in DocumentFixtures.detail(id: id) }

    private func screens(onTasksChanged: @escaping @MainActor () -> Void = {}) throws -> WorkspaceScreens {
        let store = ConnectionStore(secrets: InMemorySecretStore())
        let connection = ServerConnection(urls: [Self.url], caCertificateDER: nil, deviceID: UUID(), userName: "Jij")
        try store.save(connection, token: "tok")
        return WorkspaceScreens(
            documents: WorkspaceDocuments(workspaceID: UUID(), connection: connection, store: store, server: server),
            uploads: FakeUploadQueue(), canScan: true, camera: FakeScanCamera(.allowed), openSettings: {},
            onTasksChanged: onTasksChanged, onRevoked: {}, onMissingPairing: {}
        )
    }

    private func menuCountCalls() -> Int {
        server.calls.filter { if case .menuCounts = $0 { true } else { false } }.count
    }

    @Test func aChangedTaskCountsTheTabsAgainAndTellsTheApp() async throws {
        var told = 0
        let screens = try screens(onTasksChanged: { told += 1 })
        server.onMenuCounts { _ in MenuCounts(inbox: 0, myPostUnread: 0, myTasks: 1, myTasksOverdue: 0) }
        await screens.tabs.refreshCounts()
        #expect(screens.tabs.badge(for: .tasks) == 1)

        server.onMenuCounts { _ in MenuCounts(inbox: 0, myPostUnread: 0, myTasks: 0, myTasksOverdue: 0) }
        screens.tasksChanged()
        for _ in 0..<50 where screens.tabs.badge(for: .tasks) != nil { await Task.yield() }

        #expect(told == 1)
        #expect(screens.tabs.badge(for: .tasks) == nil)
        #expect(menuCountCalls() >= 2)
    }

    @Test func aListsOwnTaskChangeCountsTheTabsToo() async throws {
        let screens = try screens()
        server.onMenuCounts { _ in MenuCounts(inbox: 0, myPostUnread: 0, myTasks: 2, myTasksOverdue: 0) }
        await screens.tabs.refreshCounts()
        server.onMenuCounts { _ in MenuCounts(inbox: 0, myPostUnread: 0, myTasks: 1, myTasksOverdue: 0) }

        screens.inbox.onTasksChanged()
        for _ in 0..<50 where screens.tabs.badge(for: .tasks) == 2 { await Task.yield() }

        #expect(screens.tabs.badge(for: .tasks) == 1)
    }
}
