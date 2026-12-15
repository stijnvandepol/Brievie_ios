import Foundation
import Synchronization

/// The documents of the demo: a `DocumentServer` that answers from `DemoDataset`, in memory. There is no network
/// behind it, nothing is stored, and what the user changes (confirming a letter, ticking a task) lives only until
/// the demo ends. The app talks to it exactly as it talks to a real server, so no screen knows about the demo.
public final class DemoDocumentServer: DocumentServer {
    private let state: Mutex<DemoDataset>

    public init(now: Date = Date(), timeZone: TimeZone = .current) {
        state = Mutex(DemoDataset(now: now, timeZone: timeZone))
    }

    /// The id of the demo's one workspace.
    public static var workspaceID: UUID { DemoDataset.workspaceID }
    /// The member the demo is signed in as.
    public static var currentUser: UUID { DemoDataset.meID }

    func read<Value>(_ body: (DemoDataset) throws -> Value) rethrows -> Value {
        try state.withLock { try body($0) }
    }

    func change<Value>(_ body: (inout DemoDataset) throws -> Value) rethrows -> Value {
        try state.withLock { try body(&$0) }
    }

    static let notFound = ServerError.other("document_not_found")

    // MARK: - Letters

    public func documents(in scope: DocumentScope, filter: DocumentFilter) async throws -> [DocumentSummary] {
        read { data in
            data.live.filter { data.matches($0, filter) }.sorted { $0.createdAt > $1.createdAt }
                .map { data.summary(of: $0) }
        }
    }

    public func inboxCounts(in scope: DocumentScope) async throws -> InboxCounts {
        read { data in
            InboxCounts(new: 0, review: data.live.filter { !$0.isReviewed }.count, unassigned: 0)
        }
    }

    public func document(_ id: UUID, in scope: DocumentScope) async throws -> DocumentDetail {
        try read { data in
            guard let slot = data.index(of: id) else { throw Self.notFound }
            return data.detail(of: data.letters[slot])
        }
    }

    public func pageImage(document id: UUID, index: Int, in scope: DocumentScope) async throws -> Data {
        let text = try read { data -> String in
            guard let slot = data.index(of: id), data.letters[slot].pageTexts.indices.contains(index - 1) else {
                throw ServerError.other("page_not_found")
            }
            return data.letters[slot].pageTexts[index - 1]
        }
        guard let jpeg = DemoPageImage.jpeg(text: text) else { throw ServerError.incompatible }
        return jpeg
    }

    public func confirm(_ id: UUID, review: ConfirmedReview, in scope: DocumentScope) async throws -> DocumentDetail {
        try change { data in
            guard data.confirm(id, review: review), let slot = data.index(of: id) else { throw Self.notFound }
            return data.detail(of: data.letters[slot])
        }
    }

    public func retryProcessing(_ id: UUID, in scope: DocumentScope) async throws -> DocumentDetail {
        try await document(id, in: scope)
    }

    public func handleDocument(
        _ id: UUID, taskIDs: [UUID], paymentsConfirmed: Bool, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        try change { data in
            guard let slot = data.index(of: id) else { throw Self.notFound }
            let pays = data.letters[slot].tasks.contains { taskIDs.contains($0.id) && $0.type == "pay" }
            if pays, !paymentsConfirmed { throw ServerError.other("payment_not_confirmed") }
            for spot in data.letters[slot].tasks.indices where taskIDs.contains(data.letters[slot].tasks[spot].id) {
                data.letters[slot].tasks[spot].isDone = true
            }
            return data.detail(of: data.letters[slot])
        }
    }

    public func markRead(_ id: UUID, in scope: DocumentScope) async throws {
        change { data in
            if let slot = data.index(of: id) { data.letters[slot].isUnread = false }
        }
    }

    public func markUnread(_ id: UUID, in scope: DocumentScope) async throws {
        change { data in
            if let slot = data.index(of: id) { data.letters[slot].isUnread = true }
        }
    }

    public func markRead(_ ids: [UUID], in scope: DocumentScope) async throws -> Int {
        change { data in
            var marked = 0
            for slot in data.letters.indices where ids.contains(data.letters[slot].id) && data.letters[slot].isUnread {
                data.letters[slot].isUnread = false
                marked += 1
            }
            return marked
        }
    }

    // MARK: - Persons, labels and suggestions

    public func persons(in scope: DocumentScope) async throws -> [Person] {
        read(\.persons)
    }

    public func createPerson(named name: String, in scope: DocumentScope) async throws -> Person {
        change { data in
            let person = Person(id: UUID(), displayName: name, nameVariants: [], isArchived: false)
            data.persons.append(person)
            return person
        }
    }

    public func labels(in scope: DocumentScope) async throws -> [DocumentLabel] {
        read(\.labels)
    }

    public func setAddressees(_ ids: [UUID], document: UUID, in scope: DocumentScope) async throws -> DocumentDetail {
        try change { data in
            guard let slot = data.index(of: document) else { throw Self.notFound }
            data.letters[slot].addresseeIDs = ids
            return data.detail(of: data.letters[slot])
        }
    }

    public func setLabels(_ ids: [UUID], document: UUID, in scope: DocumentScope) async throws -> DocumentDetail {
        try change { data in
            guard let slot = data.index(of: document) else { throw Self.notFound }
            data.letters[slot].labelIDs = ids
            return data.detail(of: data.letters[slot])
        }
    }

    public func acceptSuggestion(
        _ id: UUID, document: UUID, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        try change { data in
            data.accept(id, in: document)
            guard let slot = data.index(of: document) else { throw Self.notFound }
            return data.detail(of: data.letters[slot])
        }
    }

    public func dismissSuggestion(
        _ id: UUID, document: UUID, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        try change { data in
            data.dismiss(id, in: document)
            guard let slot = data.index(of: document) else { throw Self.notFound }
            return data.detail(of: data.letters[slot])
        }
    }

    // MARK: - Tasks

    public func openTasks(in scope: DocumentScope) async throws -> [WorkspaceTask] {
        read { $0.tasks(done: false) }
    }

    public func completeTask(_ id: UUID, in scope: DocumentScope) async throws -> WorkspaceTask {
        try change { data in
            guard let task = data.setTask(id, { $0.isDone = true }) else { throw ServerError.other("task_not_found") }
            return task
        }
    }

    public func reopenTask(_ id: UUID, in scope: DocumentScope) async throws -> WorkspaceTask {
        try change { data in
            guard let task = data.setTask(id, { $0.isDone = false }) else { throw ServerError.other("task_not_found") }
            return task
        }
    }

    public func myTasks(part: MyTasksPart, status: MyTasksStatus, in scope: DocumentScope) async throws -> MyTasks {
        try await myTasks(part: part, status: status, includeWaiting: false, in: scope)
    }

    public func myTasks(
        part: MyTasksPart, status: MyTasksStatus, includeWaiting: Bool, in scope: DocumentScope
    ) async throws -> MyTasks {
        read { data in
            // Every demo task is the member's own, so "Op te pakken" stays empty.
            let items = part == .toPickUp
                ? [] : data.tasks(done: status == .done, includeWaiting: includeWaiting)
            return MyTasks(items: items, today: data.today, hasPerson: true, split: false)
        }
    }

    public func myTaskCounts(in scope: DocumentScope) async throws -> MyTaskCounts {
        read { data in
            let open = data.tasks(done: false)
            return MyTaskCounts(
                mine: open.count, overdue: open.filter { $0.group == .overdue }.count,
                withinWeek: open.filter { $0.group == .withinWeek }.count,
                needsDate: open.filter(\.needsDeadline).count
            )
        }
    }

    public func assignTask(_ id: UUID, to user: UUID?, in scope: DocumentScope) async throws -> WorkspaceTask {
        try change { data in
            let name = user == DemoDataset.meID ? DemoStrings.personMe : ""
            guard let task = data.setTask(id, { $0.assignedToID = user; $0.assignedToName = name }) else {
                throw ServerError.other("task_not_found")
            }
            return task
        }
    }

    public func taskAssignees(_ id: UUID, in scope: DocumentScope) async throws -> [TaskAssignee] {
        [TaskAssignee(id: DemoDataset.meID, name: DemoStrings.personMe, isMe: true)]
    }

    public func setTaskDeadline(
        _ id: UUID, to deadline: CalendarDate?, in scope: DocumentScope
    ) async throws -> WorkspaceTask {
        try change { data in
            guard let task = data.setTask(id, { task in
                task = ConfirmedTask(
                    id: task.id, type: task.type, description: task.description, deadline: deadline,
                    deadlineSource: "manual", deadlineQuote: "", isDone: task.isDone, amount: task.amount,
                    assignedToID: task.assignedToID, assignedToName: task.assignedToName
                )
            }) else { throw ServerError.other("task_not_found") }
            return task
        }
    }

    public func setTaskWaiting(
        _ id: UUID, until: CalendarDate?, in scope: DocumentScope
    ) async throws -> WorkspaceTask {
        try change { data in
            guard let task = data.setTask(id, { $0.waitingUntil = until }) else {
                throw ServerError.other("task_not_found")
            }
            return task
        }
    }

    public func snoozeTask(
        _ id: UUID, until: CalendarDate?, in scope: DocumentScope
    ) async throws -> WorkspaceTask {
        try change { data in
            guard let task = data.setTask(id, { $0.snoozedUntil = until }) else {
                throw ServerError.other("task_not_found")
            }
            return task
        }
    }

    public func currentUserID(in scope: DocumentScope) async throws -> UUID {
        DemoDataset.meID
    }

    // MARK: - Menu

    public func menuCounts(in scope: DocumentScope) async throws -> MenuCounts {
        read { data in
            let open = data.tasks(done: false)
            let unread = data.live.filter { $0.isUnread && $0.addresseeIDs.contains(DemoDataset.meID) }
            return MenuCounts(
                inbox: data.live.filter { !$0.isReviewed }.count, myPostUnread: unread.count,
                myTasks: open.count, myTasksOverdue: open.filter { $0.group == .overdue }.count,
                lingering: 0, showsLingering: false, hasPerson: true
            )
        }
    }

    public func lingeringLetters(in scope: DocumentScope) async throws -> LingeringLetters {
        LingeringLetters(tooLongInInbox: [], notOpened: [], inboxDays: 2, unopenedDays: 5)
    }
}
