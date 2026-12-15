import Foundation

/// The in-memory world of the demo: one workspace with a few made-up letters, their tasks, persons and labels.
/// A plain value with pure transitions; `DemoDocumentServer` keeps one behind a lock. Nothing here touches the
/// network, the disk or the Keychain, and no person has a name: the people are roles.
struct DemoDataset: Sendable {
    /// One letter as the demo server holds it.
    struct Letter: Sendable {
        let id: UUID
        var sender: String
        var documentType: String
        var letterDate: CalendarDate?
        let createdAt: Date
        var summaryText: String
        var summaryByAI: Bool
        let pageTexts: [String]
        var proposals: [Proposal]
        var suggestions: [Suggestion]
        var tasks: [ConfirmedTask]
        var labelIDs: [UUID]
        var addresseeIDs: [UUID]
        var isReviewed: Bool
        var isUnread: Bool
        var trashedAt: Date?
        /// "Privé maken": the letter's `restricted` visibility. Nothing else in the demo hides on it (one member).
        var isPrivate = false
    }

    let today: CalendarDate
    var persons: [Person]
    var labels: [DocumentLabel]
    var letters: [Letter]

    init(now: Date = Date(), timeZone: TimeZone = .current) {
        let today = CalendarDate(now, in: timeZone)
        self.today = today
        persons = [
            Person(id: Self.meID, displayName: DemoStrings.personMe, nameVariants: [], isArchived: false),
            Person(id: Self.partnerID, displayName: DemoStrings.personPartner, nameVariants: [], isArchived: false)
        ]
        labels = [
            DocumentLabel(id: Self.healthLabelID, name: DemoStrings.labelHealth, colorKey: "green"),
            DocumentLabel(id: Self.taxLabelID, name: DemoStrings.labelTax, colorKey: "blue"),
            DocumentLabel(id: Self.homeLabelID, name: DemoStrings.labelHome, colorKey: "orange")
        ]
        letters = [
            Self.taxLetter(today: today, now: now), Self.energyLetter(today: today, now: now),
            Self.doctorLetter(today: today, now: now), Self.wasteLetter(today: today, now: now)
        ]
    }

    // MARK: - Reading

    func index(of id: UUID) -> Int? {
        letters.firstIndex { $0.id == id }
    }

    /// Whole days from `today` to `date`; negative when it has passed.
    func days(until date: CalendarDate) -> Int {
        let utc = TimeZone(identifier: "UTC") ?? .gmt
        let seconds = date.date(in: utc).timeIntervalSince(today.date(in: utc))
        return Int((seconds / 86_400).rounded())
    }

    func isOverdue(_ letter: Letter) -> Bool {
        letter.tasks.contains { task in
            !task.isDone && task.waitingUntil == nil && (task.deadline.map { days(until: $0) < 0 } ?? false)
        }
    }

    func status(of letter: Letter) -> LetterStatus {
        guard letter.isReviewed else { return .new }
        let open = letter.tasks.filter { !$0.isDone }
        if open.isEmpty { return .handled }
        return open.allSatisfy { $0.waitingUntil != nil } ? .waiting : .open
    }

    func summary(of letter: Letter) -> DocumentSummary {
        let proposedSender = letter.proposals.first { $0.field == "sender" }?.value ?? ""
        return DocumentSummary(
            id: letter.id, clientID: letter.id, status: letter.isReviewed ? .done : .needsReview,
            pageCount: letter.pageTexts.count,
            createdAt: letter.createdAt, sender: letter.sender, documentType: letter.documentType,
            letterDate: letter.letterDate, inboxState: letter.isReviewed ? .sorted : .review,
            addresseeIDs: letter.addresseeIDs, labelIDs: letter.labelIDs, openSuggestionCount: letter.suggestions.count,
            confirmedByAI: false, proposedSender: letter.isReviewed ? "" : proposedSender,
            isUnread: letter.isUnread, letterStatus: status(of: letter), isOverdue: isOverdue(letter),
            waitingUntil: nil, archive: DocumentArchiveFields(isPrivate: letter.isPrivate)
        )
    }

    func detail(of letter: Letter) -> DocumentDetail {
        DocumentDetail(
            summary: summary(of: letter), failureCode: "", summaryText: letter.summaryText,
            summaryByAI: letter.summaryByAI, pageTexts: letter.pageTexts, proposals: letter.proposals,
            tasks: letter.tasks, suggestions: letter.suggestions, canMakePublic: letter.isPrivate, sharedUserIDs: []
        )
    }

    func workspaceTask(_ task: ConfirmedTask, in letter: Letter) -> WorkspaceTask {
        let left = task.deadline.map { days(until: $0) }
        let group: TaskGroup = switch left {
        case nil: .noDate
        case let value? where value < 0: .overdue
        case let value? where value <= 7: .withinWeek
        default: .later
        }
        return WorkspaceTask(
            id: task.id, type: task.type, description: task.description, deadline: task.deadline, isDone: task.isDone,
            documentID: letter.id, sender: letter.sender, deadlineSource: task.deadlineSource,
            deadlineQuote: task.deadlineQuote, termQuote: task.termQuote, needsDeadline: task.deadline == nil,
            amount: task.amount, daysLeft: left, group: group, reason: .assigned, forNames: [],
            assignedToID: task.assignedToID, assignedToName: task.assignedToName, documentType: letter.documentType,
            canEdit: true, createdByAI: task.createdByAI, permissions: task.permissions,
            waitingUntil: task.waitingUntil, waitOver: task.waitOver, snoozedUntil: task.snoozedUntil
        )
    }

    /// The tasks of the reviewed letters a member sees, by deadline (undated last): the open ones, or the done ones.
    func tasks(done: Bool, includeWaiting: Bool = true) -> [WorkspaceTask] {
        var found: [WorkspaceTask] = []
        for letter in live where letter.isReviewed {
            for task in letter.tasks where task.isDone == done && (includeWaiting || task.waitingUntil == nil) {
                found.append(workspaceTask(task, in: letter))
            }
        }
        let never = CalendarDate(year: 9_999, month: 12, day: 31)
        return found.sorted { ($0.deadline ?? never) < ($1.deadline ?? never) }
    }

    /// The letters a member sees: not in the trash.
    var live: [Letter] {
        letters.filter { $0.trashedAt == nil }
    }

    func matches(_ letter: Letter, _ filter: DocumentFilter) -> Bool {
        if let state = filter.inboxState, summary(of: letter).inboxState != state { return false }
        if let person = filter.personID, !letter.addresseeIDs.contains(person) { return false }
        if let label = filter.labelID, !letter.labelIDs.contains(label) { return false }
        if filter.addressedToMe, !letter.addresseeIDs.contains(Self.meID) { return false }
        if filter.unreadOnly, !letter.isUnread { return false }
        return true
    }

    // MARK: - Changing

    /// "Bevestigen": the user's reviewed version replaces the proposals; the tasks become real.
    mutating func confirm(_ id: UUID, review: ConfirmedReview) -> Bool {
        guard let slot = index(of: id) else { return false }
        letters[slot].sender = review.sender
        letters[slot].documentType = review.documentType
        letters[slot].letterDate = review.letterDate
        letters[slot].summaryText = review.summary
        letters[slot].summaryByAI = review.summaryByAI
        letters[slot].tasks = review.tasks.map { draft in
            ConfirmedTask(
                id: UUID(), type: draft.type, description: draft.description, deadline: draft.deadline,
                deadlineSource: draft.deadlineSource, deadlineQuote: draft.deadlineQuote,
                amount: TaskAmount.parse(input: draft.amount, locale: Locale(identifier: "nl_NL")),
                assignedToID: Self.meID, assignedToName: DemoStrings.personMe
            )
        }
        if review.setsOrganisation {
            letters[slot].addresseeIDs = review.addresseeIDs
            letters[slot].labelIDs = review.labelIDs
        }
        letters[slot].proposals = []
        letters[slot].suggestions = []
        letters[slot].isReviewed = true
        return true
    }

    /// "Privé maken" and "Niet meer privé".
    mutating func setPrivate(_ id: UUID, _ isPrivate: Bool) -> Bool {
        guard let slot = index(of: id) else { return false }
        letters[slot].isPrivate = isPrivate
        return true
    }

    mutating func setTask(_ id: UUID, _ change: (inout ConfirmedTask) -> Void) -> (WorkspaceTask)? {
        for position in letters.indices {
            if let spot = letters[position].tasks.firstIndex(where: { $0.id == id }) {
                change(&letters[position].tasks[spot])
                return workspaceTask(letters[position].tasks[spot], in: letters[position])
            }
        }
        return nil
    }

    mutating func accept(_ suggestionID: UUID, in id: UUID) {
        guard let slot = index(of: id), let found = letters[slot].suggestions.first(where: { $0.id == suggestionID })
        else { return }
        switch found.action {
        case .addLabel where !letters[slot].labelIDs.contains(found.targetID):
            letters[slot].labelIDs.append(found.targetID)
        case .addAddressee where !letters[slot].addresseeIDs.contains(found.targetID):
            letters[slot].addresseeIDs.append(found.targetID)
        default: break
        }
        letters[slot].suggestions.removeAll { $0.id == suggestionID }
    }

    mutating func dismiss(_ suggestionID: UUID, in id: UUID) {
        guard let slot = index(of: id) else { return }
        letters[slot].suggestions.removeAll { $0.id == suggestionID }
    }
}
