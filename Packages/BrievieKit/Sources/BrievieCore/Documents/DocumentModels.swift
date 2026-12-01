import Foundation

/// Raw values match the API. API v1 is additive: a status this app does not know yet is `.unknown`.
public enum DocumentStatus: String, Sendable {
    case processing
    case needsReview = "needs_review"
    case done
    case failed
    case unknown
}

public struct DocumentSummary: Equatable, Sendable, Identifiable {
    public let id: UUID
    /// The id the uploading app chose: equal to the upload queue item's id.
    public let clientID: UUID
    public let status: DocumentStatus
    public let pageCount: Int
    public let createdAt: Date
    public let sender: String
    public let documentType: String
    public let letterDate: CalendarDate?
    public let inboxState: InboxState
    /// The persons the letter is addressed to.
    public let addresseeIDs: [UUID]
    public let labelIDs: [UUID]
    public let openSuggestionCount: Int
    /// The AI confirmed the letter itself (the workspace's autopilot); nobody checked it.
    public let confirmedByAI: Bool
    /// Labels and addressees the AI or a rule put on the letter by itself and nobody confirmed yet.
    public let autoLabelIDs: [UUID]
    public let autoAddresseeIDs: [UUID]
    /// The sender the AI proposed for a letter waiting for review; empty when the server does not list it (before
    /// host PR #25) or has none. A proposal, never the confirmed `sender`.
    public let proposedSender: String
    /// How many open duplicate pairs this letter is in (0 from a server before host PR #34).
    public let openDuplicateCount: Int
    /// "Ongelezen": the member has not opened this letter yet (false from a server before host PR #44).
    public var isUnread: Bool
    /// The letter's status (`.none` from a server before host PR #50).
    public let letterStatus: LetterStatus
    /// "Te laat": an open task's date has passed (and it does not wait for a reply).
    public let isOverdue: Bool
    /// Until when the letter waits for a reply (when every open task waits).
    public let waitingUntil: CalendarDate?
    /// Kind, title, end and keep dates, and who may read it (a letter visible to everyone from an older server).
    public var archive: DocumentArchiveFields

    /// "Dubbel?": the letter is in a pair that still waits for a choice.
    public var isPossibleDuplicate: Bool { openDuplicateCount > 0 }

    /// "Automatisch door AI", as the web's lists say: confirmed by the AI, or with a label or name it put on.
    public var isAutomatic: Bool { confirmedByAI || !autoLabelIDs.isEmpty || !autoAddresseeIDs.isEmpty }

    public init(
        id: UUID, clientID: UUID, status: DocumentStatus, pageCount: Int, createdAt: Date, sender: String,
        documentType: String, letterDate: CalendarDate?, inboxState: InboxState = .sorted,
        addresseeIDs: [UUID] = [], labelIDs: [UUID] = [], openSuggestionCount: Int = 0,
        confirmedByAI: Bool = false, autoLabelIDs: [UUID] = [], autoAddresseeIDs: [UUID] = [],
        proposedSender: String = "", openDuplicateCount: Int = 0, isUnread: Bool = false,
        letterStatus: LetterStatus = .none, isOverdue: Bool = false, waitingUntil: CalendarDate? = nil,
        archive: DocumentArchiveFields = DocumentArchiveFields()
    ) {
        self.id = id
        self.clientID = clientID
        self.status = status
        self.pageCount = pageCount
        self.createdAt = createdAt
        self.sender = sender
        self.documentType = documentType
        self.letterDate = letterDate
        self.inboxState = inboxState
        self.addresseeIDs = addresseeIDs
        self.labelIDs = labelIDs
        self.openSuggestionCount = openSuggestionCount
        self.confirmedByAI = confirmedByAI
        self.autoLabelIDs = autoLabelIDs
        self.autoAddresseeIDs = autoAddresseeIDs
        self.proposedSender = proposedSender
        self.openDuplicateCount = openDuplicateCount
        self.isUnread = isUnread
        self.letterStatus = letterStatus
        self.isOverdue = isOverdue
        self.waitingUntil = waitingUntil
        self.archive = archive
    }

    /// An own document (not post).
    public var isOwnDocument: Bool { archive.kind == .document }
}

/// One value the server proposes for a document, with where it was read and how sure the AI is.
public struct Proposal: Equatable, Sendable {
    public let field: String
    /// 0 for values about the document; 1...n ties the values of one proposed action together.
    public let group: Int
    public let value: String
    /// The words in the letter the value was read from; empty for generated text.
    public let quote: String
    public let confidence: Decimal
    public let needsAttention: Bool
    public let provider: String
    public let model: String

    public init(
        field: String, group: Int, value: String, quote: String, confidence: Decimal, needsAttention: Bool,
        provider: String, model: String
    ) {
        self.field = field
        self.group = group
        self.value = value
        self.quote = quote
        self.confidence = confidence
        self.needsAttention = needsAttention
        self.provider = provider
        self.model = model
    }
}

public struct DocumentDetail: Equatable, Sendable {
    public let summary: DocumentSummary
    /// Why processing failed; empty otherwise.
    public let failureCode: String
    public let summaryText: String
    public let summaryByAI: Bool
    /// The recognised text per page, in page order.
    public let pageTexts: [String]
    public let proposals: [Proposal]
    public let tasks: [ConfirmedTask]
    /// The open suggestions for addressees and labels this app knows how to show.
    public let suggestions: [Suggestion]
    /// "Niet meer privé" is allowed for this member (an addressee, or nobody addressed reads it).
    public let canMakePublic: Bool
    public let sharedUserIDs: [UUID]

    public init(
        summary: DocumentSummary, failureCode: String, summaryText: String, summaryByAI: Bool,
        pageTexts: [String], proposals: [Proposal], tasks: [ConfirmedTask], suggestions: [Suggestion] = [],
        canMakePublic: Bool = false, sharedUserIDs: [UUID] = []
    ) {
        self.summary = summary
        self.failureCode = failureCode
        self.summaryText = summaryText
        self.summaryByAI = summaryByAI
        self.pageTexts = pageTexts
        self.proposals = proposals
        self.tasks = tasks
        self.suggestions = suggestions
        self.canMakePublic = canMakePublic
        self.sharedUserIDs = sharedUserIDs
    }
}

/// A task as the user is about to confirm it.
public struct TaskDraft: Equatable, Sendable, Identifiable {
    public let id: UUID
    public var type: String
    public var description: String
    public var deadline: CalendarDate?
    /// `in_document` (then `deadlineQuote` holds the words from the letter) or `manual`.
    public var deadlineSource: String
    public var deadlineQuote: String
    public var needsAttention: Bool
    /// The amount of a payment: as typed in the review (the user's notation), the API's decimal string ("1234.56")
    /// once confirmed; empty when unknown.
    public var amount: String

    public init(
        id: UUID = UUID(), type: String, description: String, deadline: CalendarDate?, deadlineSource: String,
        deadlineQuote: String, needsAttention: Bool, amount: String = ""
    ) {
        self.id = id
        self.type = type
        self.description = description
        self.deadline = deadline
        self.deadlineSource = deadlineSource
        self.deadlineQuote = deadlineQuote
        self.needsAttention = needsAttention
        self.amount = amount
    }
}

/// What the user confirmed in the review. Nothing becomes a task without it.
public struct ConfirmedReview: Equatable, Sendable {
    public var sender: String
    public var documentType: String
    public var letterDate: CalendarDate?
    public var summary: String
    public var summaryByAI: Bool
    public var tasks: [TaskDraft]
    public var addresseeIDs: [UUID]
    public var labelIDs: [UUID]
    /// Whether the server sets the addressees and labels to the two lists. False leaves them as they are
    /// (and is what a review without the organise lists sends).
    public var setsOrganisation: Bool

    public init(
        sender: String, documentType: String, letterDate: CalendarDate?, summary: String, summaryByAI: Bool,
        tasks: [TaskDraft], addresseeIDs: [UUID] = [], labelIDs: [UUID] = [], setsOrganisation: Bool = false
    ) {
        self.sender = sender
        self.documentType = documentType
        self.letterDate = letterDate
        self.summary = summary
        self.summaryByAI = summaryByAI
        self.tasks = tasks
        self.addresseeIDs = addresseeIDs
        self.labelIDs = labelIDs
        self.setsOrganisation = setsOrganisation
    }
}

/// Where a document call goes: one server address of the pairing, and the workspace.
public struct DocumentScope: Sendable {
    public let url: URL
    public let trust: ServerTrust
    public let token: String
    public let workspaceID: UUID

    public init(url: URL, trust: ServerTrust, token: String, workspaceID: UUID) {
        self.url = url
        self.trust = trust
        self.token = token
        self.workspaceID = workspaceID
    }
}

/// The document calls the app makes to a Brievie server. Features talk to this seam, never to the
/// generated API types. (Uploading goes through the upload queue, not through here.)
public protocol DocumentServer: Sendable {
    /// The newest documents of the workspace that match `filter`.
    func documents(in scope: DocumentScope, filter: DocumentFilter) async throws -> [DocumentSummary]
    /// The number of letters per inbox state over the whole workspace (a 1b server does not have this).
    func inboxCounts(in scope: DocumentScope) async throws -> InboxCounts
    func document(_ id: UUID, in scope: DocumentScope) async throws -> DocumentDetail
    /// The JPEG of one page (1-based index).
    func pageImage(document id: UUID, index: Int, in scope: DocumentScope) async throws -> Data
    func confirm(_ id: UUID, review: ConfirmedReview, in scope: DocumentScope) async throws -> DocumentDetail
    func retryProcessing(_ id: UUID, in scope: DocumentScope) async throws -> DocumentDetail
    func persons(in scope: DocumentScope) async throws -> [Person]
    func createPerson(named name: String, in scope: DocumentScope) async throws -> Person
    func labels(in scope: DocumentScope) async throws -> [DocumentLabel]
    /// Replaces the addressees of a document with exactly `ids`.
    func setAddressees(_ ids: [UUID], document: UUID, in scope: DocumentScope) async throws -> DocumentDetail
    /// Replaces the labels of a document with exactly `ids`.
    func setLabels(_ ids: [UUID], document: UUID, in scope: DocumentScope) async throws -> DocumentDetail
    func acceptSuggestion(_ id: UUID, document: UUID, in scope: DocumentScope) async throws -> DocumentDetail
    func dismissSuggestion(_ id: UUID, document: UUID, in scope: DocumentScope) async throws -> DocumentDetail
    /// The open tasks of the workspace, by deadline (undated last).
    func openTasks(in scope: DocumentScope) async throws -> [WorkspaceTask]
    func completeTask(_ id: UUID, in scope: DocumentScope) async throws -> WorkspaceTask
    func reopenTask(_ id: UUID, in scope: DocumentScope) async throws -> WorkspaceTask
    /// One page of a search in the letters of the workspace (a server before host PR #27 answers 404).
    func search(_ query: DocumentSearchQuery, in scope: DocumentScope) async throws -> DocumentSearchPage
    /// Puts a letter in the trash (a server before host PR #32 answers 404).
    func trash(_ id: UUID, in scope: DocumentScope) async throws -> TrashedDocument
    /// Takes a letter out of the trash; the answer is the letter as it is now.
    func restore(_ id: UUID, in scope: DocumentScope) async throws -> DocumentDetail
    func trashList(in scope: DocumentScope) async throws -> TrashList
    /// The open duplicate pairs of the workspace (a server before host PR #34 answers 404).
    func duplicates(in scope: DocumentScope) async throws -> [DuplicatePair]
    func duplicate(_ id: UUID, in scope: DocumentScope) async throws -> DuplicatePair
    /// Keeps `keep` and puts the pair's other letter in the trash; the answer is the kept letter.
    func mergeDuplicate(
        _ id: UUID, keep: UUID, completeTwinTasks: Bool, in scope: DocumentScope
    ) async throws -> DocumentDetail
    /// "Het zijn twee brieven": the pair is not asked again.
    func dismissDuplicate(_ id: UUID, in scope: DocumentScope) async throws
    /// "Mijn taken": one part of the member's tasks (a server before host PR #36 answers 404).
    func myTasks(part: MyTasksPart, status: MyTasksStatus, in scope: DocumentScope) async throws -> MyTasks
    func myTaskCounts(in scope: DocumentScope) async throws -> MyTaskCounts
    /// Gives the task to `user`; `nil` releases it.
    func assignTask(_ id: UUID, to user: UUID?, in scope: DocumentScope) async throws -> WorkspaceTask
    /// The members a task can be handed to: those who may read its letter.
    func taskAssignees(_ id: UUID, in scope: DocumentScope) async throws -> [TaskAssignee]
    /// Sets (or with `nil` removes) the deadline the user read in the letter.
    func setTaskDeadline(_ id: UUID, to deadline: CalendarDate?, in scope: DocumentScope) async throws -> WorkspaceTask
    /// The signed-in user's id, for "Ik doe dit".
    func currentUserID(in scope: DocumentScope) async throws -> UUID
    /// The numbers of the menu (host PR #44; an older server answers 404).
    func menuCounts(in scope: DocumentScope) async throws -> MenuCounts
    /// The member opened the letter: it is no longer "Ongelezen" for them.
    func markRead(_ id: UUID, in scope: DocumentScope) async throws
    func markUnread(_ id: UUID, in scope: DocumentScope) async throws
    /// "Alles gelezen": at most 200 letters; the answer is how many the server marked.
    func markRead(_ ids: [UUID], in scope: DocumentScope) async throws -> Int
    /// "Blijft liggen" (organisations, for sorters and admins; empty otherwise).
    func lingeringLetters(in scope: DocumentScope) async throws -> LingeringLetters
    /// "Mijn taken" with, when `includeWaiting`, the groups "Wacht op reactie" and "Uitgesteld" (host PR #50).
    func myTasks(
        part: MyTasksPart, status: MyTasksStatus, includeWaiting: Bool, in scope: DocumentScope
    ) async throws -> MyTasks
    /// "Brief afhandelen": ticks off exactly `taskIDs` (the open tasks the member saw) and handles the letter.
    func handleDocument(
        _ id: UUID, taskIDs: [UUID], paymentsConfirmed: Bool, in scope: DocumentScope
    ) async throws -> DocumentDetail
    /// "Wacht op reactie" until `until`; `nil` stops waiting.
    func setTaskWaiting(_ id: UUID, until: CalendarDate?, in scope: DocumentScope) async throws -> WorkspaceTask
    /// "Uitstellen" until `until` for this member only; `nil` unsnoozes.
    func snoozeTask(_ id: UUID, until: CalendarDate?, in scope: DocumentScope) async throws -> WorkspaceTask
    /// "Archief" (reviewed letters and own documents, newest first), its filter values, and an own document's edit.
    func archive(filter: ArchiveFilter, in scope: DocumentScope) async throws -> [DocumentSummary]
    func archiveFacets(in scope: DocumentScope) async throws -> ArchiveFacets
    func updateDetails(_ id: UUID, change: DocumentDetailsChange, in scope: DocumentScope) async throws
        -> DocumentDetail
    /// "Privé maken" (`isPrivate`) or "Niet meer privé"; the shares become exactly `sharedUserIDs`.
    func setVisibility(_ id: UUID, isPrivate: Bool, sharedUserIDs: [UUID], in scope: DocumentScope) async throws
    -> DocumentVisibility
}

public extension DocumentServer {
    /// For servers that predate search (the test servers): the 404 of a server without the endpoint.
    func search(_ query: DocumentSearchQuery, in scope: DocumentScope) async throws -> DocumentSearchPage {
        throw ServerError.other("http_404")
    }

    /// For servers that predate the trash: the 404 of a server without the endpoint.
    func trash(_ id: UUID, in scope: DocumentScope) async throws -> TrashedDocument {
        throw ServerError.other("http_404")
    }

    func restore(_ id: UUID, in scope: DocumentScope) async throws -> DocumentDetail {
        throw ServerError.other("http_404")
    }

    func trashList(in scope: DocumentScope) async throws -> TrashList {
        throw ServerError.other("http_404")
    }

    /// For servers that predate duplicate pairs: the 404 of a server without the endpoint.
    func duplicates(in scope: DocumentScope) async throws -> [DuplicatePair] {
        throw ServerError.other("http_404")
    }

    func duplicate(_ id: UUID, in scope: DocumentScope) async throws -> DuplicatePair {
        throw ServerError.other("http_404")
    }

    func mergeDuplicate(
        _ id: UUID, keep: UUID, completeTwinTasks: Bool, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        throw ServerError.other("http_404")
    }

    func dismissDuplicate(_ id: UUID, in scope: DocumentScope) async throws {
        throw ServerError.other("http_404")
    }

    /// For servers that predate "Mijn taken": the 404 of a server without the endpoint.
    func myTasks(part: MyTasksPart, status: MyTasksStatus, in scope: DocumentScope) async throws -> MyTasks {
        throw ServerError.other("http_404")
    }

    func myTaskCounts(in scope: DocumentScope) async throws -> MyTaskCounts {
        throw ServerError.other("http_404")
    }

    func assignTask(_ id: UUID, to user: UUID?, in scope: DocumentScope) async throws -> WorkspaceTask {
        throw ServerError.other("http_404")
    }

    func taskAssignees(_ id: UUID, in scope: DocumentScope) async throws -> [TaskAssignee] {
        throw ServerError.other("http_404")
    }

    func setTaskDeadline(
        _ id: UUID, to deadline: CalendarDate?, in scope: DocumentScope
    ) async throws -> WorkspaceTask {
        throw ServerError.other("http_404")
    }

    func currentUserID(in scope: DocumentScope) async throws -> UUID {
        throw ServerError.other("http_404")
    }

    /// For servers that predate "Mijn post" and "Ongelezen": the 404 of a server without the endpoint.
    func menuCounts(in scope: DocumentScope) async throws -> MenuCounts {
        throw ServerError.other("http_404")
    }

    func markRead(_ id: UUID, in scope: DocumentScope) async throws {
        throw ServerError.other("http_404")
    }

    func markUnread(_ id: UUID, in scope: DocumentScope) async throws {
        throw ServerError.other("http_404")
    }

    func markRead(_ ids: [UUID], in scope: DocumentScope) async throws -> Int {
        throw ServerError.other("http_404")
    }

    func lingeringLetters(in scope: DocumentScope) async throws -> LingeringLetters {
        throw ServerError.other("http_404")
    }

    /// The newest documents of the workspace, unfiltered.
    func documents(in scope: DocumentScope) async throws -> [DocumentSummary] {
        try await documents(in: scope, filter: .all)
    }
}
