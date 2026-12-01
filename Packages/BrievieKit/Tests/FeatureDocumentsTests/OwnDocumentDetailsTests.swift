import BrievieCore
@testable import FeatureDocuments
import Foundation
import Testing

/// An own document's screen: its archive fields in words and "Wijzigen", which sends only what changed.
@MainActor
@Suite struct OwnDocumentDetailsTests {
    private static let url = URL(string: "https://brievie.local") ?? URL(fileURLWithPath: "/")
    nonisolated private static let today = CalendarDate(year: 2026, month: 12, day: 1)
    private let store = ConnectionStore(secrets: InMemorySecretStore())
    private let server = FakeDocumentServer { _, id in DocumentFixtures.detail(id: id, status: .done) }

    nonisolated private static func detail(kind: DocumentKind = .document) -> DocumentDetail {
        var summary = DocumentSummary(
            id: UUID(), clientID: UUID(), status: .done, pageCount: 1, createdAt: Date(), sender: "",
            documentType: "identity", letterDate: CalendarDate(year: 2026, month: 11, day: 3)
        )
        summary.archive = DocumentArchiveFields(
            kind: kind, title: "Paspoort", expiresOn: CalendarDate(year: 2031, month: 3, day: 12), remindDays: 30,
            retainUntil: CalendarDate(year: 2035, month: 1, day: 1)
        )
        return DocumentDetail(
            summary: summary, failureCode: "", summaryText: "", summaryByAI: false, pageTexts: [], proposals: [],
            tasks: []
        )
    }

    private func model(_ detail: DocumentDetail, canEdit: Bool = true) throws -> ConfirmedDocumentModel {
        let connection = ServerConnection(urls: [Self.url], caCertificateDER: nil, deviceID: UUID(), userName: "J")
        try store.save(connection, token: "tok")
        return ConfirmedDocumentModel(
            detail: detail, persons: [], labels: [],
            documents: WorkspaceDocuments(workspaceID: UUID(), connection: connection, store: store, server: server),
            canEdit: canEdit, onRevoked: {}, onMissingPairing: {}
        )
    }

    @Test func theFieldsReadInWords() throws {
        let model = try model(Self.detail())

        #expect(model.isOwnDocument)
        #expect(model.expiryLine(today: Self.today)?.hasPrefix("Geldig tot") == true)
        #expect(model.expiryLine(today: CalendarDate(year: 2031, month: 3, day: 13)) == DocumentStrings.archiveExpired)
        #expect(model.retentionLine?.hasPrefix("Bewaren tot") == true)
    }

    @Test func onlyAMemberEditsAndOnlyAnOwnDocument() throws {
        #expect(try model(Self.detail()).canEditDetails)
        #expect(try !model(Self.detail(), canEdit: false).canEditDetails)
        #expect(try !model(Self.detail(kind: .letter)).canEditDetails)
    }

    @Test func savingSendsOnlyWhatChangedAndClearsWithAFlag() async throws {
        let model = try model(Self.detail())
        model.startEditingDetails(today: Self.today)
        model.detailsDraft?.title = "Paspoort 2026"
        model.detailsDraft?.hasExpiry = false
        model.detailsDraft?.remindDays = 90

        await model.saveDetails()

        let id = model.detail.summary.id
        let sent = server.calls.compactMap { call -> DocumentDetailsChange? in
            if case let .updateDetails(_, documentID, change) = call, documentID == id { return change }
            return nil
        }
        #expect(sent == [DocumentDetailsChange(title: "Paspoort 2026", clearExpiresOn: true)])
        #expect(model.detailsDraft == nil)
    }

    @Test func aDocumentWithoutADateGetsNoneUnlessItIsChanged() async throws {
        let base = Self.detail()
        var summary = DocumentSummary(
            id: base.summary.id, clientID: base.summary.clientID, status: .done, pageCount: 1, createdAt: Date(),
            sender: "", documentType: "identity", letterDate: nil
        )
        summary.archive = base.summary.archive
        let model = try model(DocumentDetail(
            summary: summary, failureCode: "", summaryText: "", summaryByAI: false, pageTexts: [], proposals: [],
            tasks: []
        ))
        model.startEditingDetails(today: Self.today)
        model.detailsDraft?.title = "Paspoort oud"

        await model.saveDetails()

        let sent = server.calls.compactMap { call -> DocumentDetailsChange? in
            if case let .updateDetails(_, _, change) = call { return change }
            return nil
        }
        #expect(sent == [DocumentDetailsChange(title: "Paspoort oud")])
    }

    @Test func nothingChangedSendsNothing() async throws {
        let model = try model(Self.detail())
        model.startEditingDetails(today: Self.today)

        await model.saveDetails()

        #expect(!server.calls.contains { if case .updateDetails = $0 { true } else { false } })
        #expect(model.detailsDraft == nil)
    }

    @Test func aRefusalKeepsTheSheetWithTheReason() async throws {
        server.onUpdateDetails { _, _, _ in throw ServerError.other("validation_error") }
        let model = try model(Self.detail())
        model.startEditingDetails(today: Self.today)
        model.detailsDraft?.title = "Nieuw"

        await model.saveDetails()

        #expect(model.detailsDraft != nil)
        #expect(model.detailsError == DocumentStrings.detailSaveFailed)
    }
}
