@testable import BrievieCore
import Foundation
import Testing

/// The demo: the paired app runs on in-memory servers. These tests drive them through `WorkspaceDocuments`, the way
/// the screens do, so a call the demo forgot (the protocol defaults answer "404") shows up as `.notSupported`.
@MainActor
@Suite struct DemoSessionTests {
    /// A fixed "now": noon on 15 December 2026 in UTC, so every date in the demo is known.
    static let now = Date(timeIntervalSince1970: 1_797_336_000)
    static let utc = TimeZone(identifier: "UTC") ?? .gmt

    private func make() throws -> (session: DemoSession, documents: WorkspaceDocuments) {
        let session = try DemoSession(now: Self.now, timeZone: Self.utc)
        let documents = WorkspaceDocuments(
            workspaceID: DemoDocumentServer.workspaceID, connection: session.connection, store: session.store,
            server: session.documents
        )
        return (session, documents)
    }

    private func taxID() -> UUID { DemoDataset.taxLetterID }

    @Test func theSessionStartsPairedInMemoryWithoutNetwork() throws {
        let session = try DemoSession(now: Self.now, timeZone: Self.utc)

        #expect(session.appModel.state == .ready(session.connection))
        #expect(session.connection.urls.first?.host() == "demo.brievie.invalid")
        #expect(session.connection.caCertificateDER == nil)
        #expect(try session.store.load()?.connection == session.connection)
    }

    @Test func theDemoServerKnowsOneWorkspaceWhereTheMemberMayEdit() async throws {
        let session = try DemoSession(now: Self.now, timeZone: Self.utc)

        let address = session.connection.urls[0]
        let trust = session.connection.trust

        let rows = try await session.server.workspaces(at: address, trust: trust, token: "demo")

        #expect(rows.count == 1)
        #expect(rows.first?.role == .admin)
        await #expect(throws: ServerError.other("demo")) {
            try await session.server.pair(at: address, trust: trust, code: "1", deviceName: "x")
        }
    }

    @Test func fourFictionalLettersTwoWaitForACheck() async throws {
        let (_, documents) = try make()

        let all = try await documents.list(filter: .all)
        let counts = try await documents.inboxCounts()
        let toCheck = try await documents.list(filter: DocumentFilter(inboxState: .review))

        #expect(all.count == 4)
        #expect(counts.review == 2)
        #expect(toCheck.count == 2)
        #expect(toCheck.allSatisfy { $0.letterStatus == .new })
    }

    @Test func everyCallTheScreensMakeIsAnsweredNotRefused() async throws {
        let (_, documents) = try make()
        let letter = taxID()

        _ = try await documents.list(filter: .myPost)
        _ = try await documents.detail(letter)
        _ = try await documents.persons()
        _ = try await documents.labels()
        _ = try await documents.openTasks()
        _ = try await documents.myTasks(part: .mine, status: .open, includeWaiting: true)
        _ = try await documents.myTasks(part: .toPickUp, status: .open, includeWaiting: true)
        _ = try await documents.myTaskCounts()
        _ = try await documents.menuCounts()
        _ = try await documents.currentUserID()
        _ = try await documents.lingeringLetters()
        _ = try await documents.archive(filter: ArchiveFilter())
        _ = try await documents.archiveFacets()
        _ = try await documents.pageImage(letter, index: 1)
        try await documents.markRead(letter)
        try await documents.markUnread(letter)
    }

    @Test func theTaxLetterFlagsItsDeadlineForACheck() async throws {
        let (_, documents) = try make()

        let detail = try await documents.detail(taxID())

        let deadline = detail.proposals.first { $0.field == "action_deadline" }
        #expect(deadline?.needsAttention == true)
        #expect(deadline?.value == "2026-12-24")
        #expect(detail.suggestions.count == 2)
        #expect(detail.summaryText.isEmpty)
    }

    @Test func everyQuoteIsFoundWordForWordInTheLetter() async throws {
        let (_, documents) = try make()

        for summary in try await documents.list(filter: .all) {
            let detail = try await documents.detail(summary.id)
            let text = detail.pageTexts.joined(separator: "\n")
            for proposal in detail.proposals where !proposal.quote.isEmpty {
                #expect(text.contains(proposal.quote), "\(proposal.field): \(proposal.quote)")
            }
            for suggestion in detail.suggestions where !suggestion.quote.isEmpty {
                #expect(text.contains(suggestion.quote), "suggestion: \(suggestion.quote)")
            }
        }
    }

    @Test func datesFollowToday() async throws {
        let later = Self.now.addingTimeInterval(40 * 86_400)
        let session = try DemoSession(now: later, timeZone: Self.utc)
        let documents = WorkspaceDocuments(
            workspaceID: DemoDocumentServer.workspaceID, connection: session.connection, store: session.store,
            server: session.documents
        )

        let tasks = try await documents.myTasks(part: .mine, status: .open, includeWaiting: true)
        let detail = try await documents.detail(DemoDataset.doctorLetterID)

        #expect(tasks.today == CalendarDate(year: 2027, month: 1, day: 24))
        #expect(tasks.items.allSatisfy { $0.group != .overdue })
        #expect(detail.tasks.first?.deadline == CalendarDate(year: 2027, month: 1, day: 27))
    }

    @Test func aPageIsARealJpeg() async throws {
        let (_, documents) = try make()

        let page = try await documents.pageImage(taxID(), index: 1)

        #expect(page.prefix(3) == Data([0xFF, 0xD8, 0xFF]))
        #expect(page.count > 5_000)
        await #expect(throws: DocumentsError.notFound) { try await documents.pageImage(taxID(), index: 2) }
    }

    @Test func onlyTheConfirmedLettersHaveTasks() async throws {
        let (_, documents) = try make()

        let tasks = try await documents.myTasks(part: .mine, status: .open, includeWaiting: true)
        let counts = try await documents.menuCounts()

        #expect(tasks.items.map(\.description).count == 1)
        #expect(tasks.items.first?.group == .withinWeek)
        #expect(tasks.items.first?.daysLeft == 3)
        #expect(counts.inbox == 2)
        #expect(counts.myTasks == 1)
        #expect(counts.myPostUnread == 1)
    }

    @Test func confirmingALetterMakesItsTasksAndMovesItOutOfTheInbox() async throws {
        let (_, documents) = try make()
        let draft = TaskDraft(
            type: "pay", description: "Betaal", deadline: CalendarDate(year: 2026, month: 12, day: 24),
            deadlineSource: "in_document", deadlineQuote: "vóór 24 december 2026", needsAttention: false,
            amount: "312,40"
        )
        let review = ConfirmedReview(
            sender: "Fiscaal Servicecentrum", documentType: "assessment",
            letterDate: CalendarDate(year: 2026, month: 12, day: 11), summary: "Uitleg", summaryByAI: false,
            tasks: [draft], addresseeIDs: [DemoDataset.meID], labelIDs: [DemoDataset.taxLabelID],
            setsOrganisation: true
        )

        let confirmed = try await documents.confirm(taxID(), review: review)
        let counts = try await documents.inboxCounts()
        let tasks = try await documents.myTasks(part: .mine, status: .open, includeWaiting: true)

        #expect(confirmed.summary.inboxState == .sorted)
        #expect(confirmed.summary.letterStatus == .open)
        #expect(confirmed.summary.labelIDs == [DemoDataset.taxLabelID])
        #expect(confirmed.proposals.isEmpty)
        #expect(counts.review == 1)
        #expect(tasks.items.count == 2)
        #expect(tasks.items.contains { $0.amount == Decimal(string: "312.40") && $0.daysLeft == 9 })
    }

    @Test func handlingALetterTicksItsTasksOff() async throws {
        let (_, documents) = try make()
        let doctor = DemoDataset.doctorLetterID
        let task = try #require(try await documents.detail(doctor).tasks.first)

        let handled = try await documents.handleDocument(doctor, taskIDs: [task.id], paymentsConfirmed: false)
        let open = try await documents.myTasks(part: .mine, status: .open, includeWaiting: true)

        #expect(handled.summary.letterStatus == .handled)
        #expect(open.items.isEmpty)
    }

    @Test func aPaymentNeedsItsTickBeforeTheLetterIsHandled() async throws {
        let (_, documents) = try make()
        let review = ConfirmedReview(
            sender: "Voorbeeld Energie", documentType: "annual_statement", letterDate: nil, summary: "",
            summaryByAI: false, tasks: [TaskDraft(
                type: "pay", description: "Betaal", deadline: nil, deadlineSource: "manual", deadlineQuote: "",
                needsAttention: false
            )]
        )
        let confirmed = try await documents.confirm(DemoDataset.energyLetterID, review: review)
        let task = try #require(confirmed.tasks.first)

        await #expect(throws: DocumentsError.paymentNotConfirmed) {
            try await documents.handleDocument(DemoDataset.energyLetterID, taskIDs: [task.id], paymentsConfirmed: false)
        }
        let handled = try await documents.handleDocument(
            DemoDataset.energyLetterID, taskIDs: [task.id], paymentsConfirmed: true
        )
        #expect(handled.summary.letterStatus == .handled)
    }

    @Test func aTaskCanBeTickedAndOpenedAgain() async throws {
        let (_, documents) = try make()
        let task = try #require(try await documents.openTasks().first)

        let done = try await documents.completeTask(task.id)
        let remaining = try await documents.openTasks()
        let reopened = try await documents.reopenTask(task.id)

        #expect(done.isDone)
        #expect(remaining.isEmpty)
        #expect(!reopened.isDone)
    }

    @Test func aSuggestionIsAcceptedOrDismissed() async throws {
        let (_, documents) = try make()
        let detail = try await documents.detail(taxID())
        let label = try #require(detail.suggestions.first { $0.action == .addLabel })
        let person = try #require(detail.suggestions.first { $0.action == .addAddressee })

        _ = try await documents.dismissSuggestion(person.id, document: taxID())
        let after = try await documents.acceptSuggestion(label.id, document: taxID())

        #expect(after.summary.labelIDs == [DemoDataset.taxLabelID])
        #expect(after.summary.addresseeIDs.isEmpty)
        #expect(after.suggestions.isEmpty)
    }

    @Test func readingALetterTakesItOutOfTheUnread() async throws {
        let (_, documents) = try make()

        try await documents.markRead(DemoDataset.doctorLetterID)

        #expect(try await documents.menuCounts().myPostUnread == 0)
    }

    @Test func theTrashHoldsALetterAndGivesItBack() async throws {
        let (_, documents) = try make()

        _ = try await documents.trash(DemoDataset.wasteLetterID)
        let list = try await documents.trashList()
        let remaining = try await documents.list(filter: .all)
        _ = try await documents.restore(DemoDataset.wasteLetterID)

        #expect(list.items.count == 1)
        #expect(remaining.count == 3)
        #expect(try await documents.list(filter: .all).count == 4)
    }

    @Test func searchFindsTheSenderAndAWordInTheLetter() async throws {
        let (_, documents) = try make()

        let bySender = try await documents.search(DocumentSearchQuery(text: "energie"))
        let byWord = try await documents.search(DocumentSearchQuery(text: "bezwaar"))
        let none = try await documents.search(DocumentSearchQuery(text: "zzzz"))

        #expect(bySender.hits.map(\.document.id) == [DemoDataset.energyLetterID])
        #expect(byWord.hits.map(\.document.id) == [DemoDataset.taxLetterID])
        #expect(none.hits.isEmpty)
    }

    @Test func aScanIsNeitherKeptNorSent() async throws {
        let queue = DemoUploadQueue()

        await #expect(throws: UploadQueueError.demo) {
            try await queue.enqueue(pages: [], workspaceID: DemoDataset.workspaceID)
        }
        #expect(await queue.items().isEmpty)
    }

    @Test func leavingTheDemoForgetsEverythingWithoutTouchingAServer() async throws {
        let session = try DemoSession(now: Self.now, timeZone: Self.utc)

        let ended = await session.appModel.unpair(session.unpairing)

        #expect(ended)
        #expect(session.appModel.state == .unpaired(notice: nil))
        #expect(try session.store.load() == nil)
    }

    @Test func theDemoWordsAgreeWithTheCatalog() throws {
        for (key, resolved) in DemoStrings.all {
            #expect(try CatalogParity.dutchValue(forKey: key, target: "BrievieCore") == resolved, "\(key)")
        }
    }

    @Test func noPersonHasAMadeUpName() async throws {
        let (_, documents) = try make()

        let names = try await documents.persons().map(\.displayName)

        #expect(names == [DemoStrings.personMe, DemoStrings.personPartner])
    }
}
