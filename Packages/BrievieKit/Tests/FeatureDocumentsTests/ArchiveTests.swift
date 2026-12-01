import BrievieCore
import BrievieScan
import CoreGraphics
@testable import FeatureDocuments
import Foundation
import Testing

/// "Archief": rows in the archive's words, the filters, and "Dit document bewaren" after a scan.
@MainActor
@Suite struct ArchiveTests {
    private static let url = URL(string: "https://brievie.local") ?? URL(fileURLWithPath: "/")
    private static let today = CalendarDate(year: 2026, month: 12, day: 1)
    private let store = ConnectionStore(secrets: InMemorySecretStore())
    private let server = FakeDocumentServer { _, id in DocumentFixtures.detail(id: id, status: .done) }

    private func model() throws -> ArchiveModel {
        let connection = ServerConnection(urls: [Self.url], caCertificateDER: nil, deviceID: UUID(), userName: "J")
        try store.save(connection, token: "tok")
        return ArchiveModel(
            documents: WorkspaceDocuments(workspaceID: UUID(), connection: connection, store: store, server: server),
            today: { Self.today }, onRevoked: {}, onMissingPairing: {}
        )
    }

    nonisolated private static func document(
        title: String, expires: CalendarDate? = nil, kind: DocumentKind = .document
    ) -> DocumentSummary {
        var summary = DocumentFixtures.summary(status: .done, sender: "Gemeente")
        summary.archive = DocumentArchiveFields(kind: kind, title: title, expiresOn: expires)
        return summary
    }

    @Test func anOwnDocumentIsNamedByItsTitleWithItsEndDate() async throws {
        server.onArchive { _, _ in
            [
                Self.document(title: "Paspoort", expires: CalendarDate(year: 2031, month: 3, day: 12)),
                Self.document(title: "Rijbewijs", expires: CalendarDate(year: 2026, month: 11, day: 30)),
                Self.document(title: "", kind: .letter)
            ]
        }
        let model = try model()

        await model.load()

        #expect(model.state == .loaded)
        #expect(model.items.map(\.row.title) == ["Paspoort", "Rijbewijs", "Gemeente"])
        #expect(model.items[0].expiry?.hasPrefix("Geldig tot") == true)
        #expect(!model.items[0].isExpired)
        #expect(model.items[1].expiry == DocumentStrings.archiveExpired)
        #expect(model.items[1].isExpired)
        #expect(model.items[2].expiry == nil)
        #expect(!model.items[2].isOwnDocument)
        #expect(model.items[0].accessibilityLabel.hasPrefix(DocumentStrings.archiveKindDocument))
        #expect(model.countLine == "3 documenten")
        #expect(DocumentTypes.taskTypeLabel("expiry") == "Verloopt")
    }

    @Test func filtersGoToTheServerAndTheEmptyTextFollowsThem() async throws {
        let model = try model()
        await model.load()
        #expect(model.emptyText == DocumentStrings.archiveEmpty)

        let filter = ArchiveFilter(kind: .document, year: 2026, expiring: true)
        await model.apply(filter)

        #expect(server.calls.contains(.archive(Self.url, filter)))
        #expect(model.emptyText == DocumentStrings.archiveEmptyFiltered)
        #expect(model.filter.count == 3)

        await model.clearFilters()
        #expect(model.filter.isEmpty)
    }

    @Test func facetChoicesCarryTheServersCounts() async throws {
        server.onArchiveFacets { _ in
            ArchiveFacets(
                kinds: [ArchiveFacet(value: "document", count: 2), ArchiveFacet(value: "folder", count: 1)],
                types: [ArchiveFacet(value: "identity", count: 2)], senders: [ArchiveFacet(value: "", count: 4)],
                years: [ArchiveFacet(value: "2026", count: 5)]
            )
        }
        let model = try model()

        await model.load()

        #expect(model.kindChoices.map(\.1) == ["Eigen document (2)"])
        #expect(model.typeChoices.map(\.1) == ["Identiteitsbewijs (2)"])
        #expect(model.senderChoices.isEmpty)
        #expect(model.yearChoices.map(\.0) == [2026])
    }

    @Test func anOlderServerSaysToUpdate() async throws {
        server.onArchive { _, _ in throw ServerError.other("http_404") }
        let model = try model()

        await model.load()

        #expect(model.state == .failed(message: DocumentStrings.archiveNotSupported))
    }

    // MARK: - Dit document bewaren

    @Test func theFormStartsWithATitleAndASensitiveTypeIsPrivate() {
        var form = OwnDocumentForm(today: Self.today)
        #expect(form.canSave)
        #expect(form.documentType == "other")
        #expect(!form.isPrivate)

        form.setType("identity")
        #expect(form.isPrivate)
        form.setType("diploma")
        #expect(!form.isPrivate)

        form.setPrivate(true)
        form.setType("warranty")
        #expect(form.isPrivate, "The member's own choice stays")

        form.setType("not-a-type")
        #expect(form.documentType == "other")
    }

    @Test func aTitleIsRequired() {
        var form = OwnDocumentForm(today: Self.today)
        form.title = "   "
        #expect(!form.canSave)
    }

    @Test func theUploadCarriesWhatWasChosen() {
        let person = UUID()
        var form = OwnDocumentForm(today: Self.today, ownPersonID: person)
        form.title = " Paspoort "
        form.setType("identity")
        form.hasExpiry = true
        form.expiresOn = CalendarDate(year: 2031, month: 3, day: 12)
        form.remindDays = 90

        let upload = form.upload

        #expect(upload.title == "Paspoort")
        #expect(upload.documentType == "identity")
        #expect(upload.personIDs == [person])
        #expect(upload.documentDate == Self.today)
        #expect(upload.expiresOn == CalendarDate(year: 2031, month: 3, day: 12))
        #expect(upload.remindDays == 90)
        #expect(upload.retainUntil == nil)
        #expect(upload.isPrivate)
    }

    @Test func savingAnOwnDocumentAsksTheFormFirstThenQueuesOneDocument() async {
        let queue = FakeUploadQueue()
        let scan = ScanFlowModel(
            workspaceID: UUID(), uploads: queue, recognizer: ScanFlowModelTests.Recognizer(), isOwnDocument: true
        )
        await scan.process([ScanFlowModelTests().image()])

        await scan.save()
        #expect(scan.showsForm)
        #expect(queue.enqueued.isEmpty)

        scan.form.title = "Diploma"
        await scan.saveDocument()

        #expect(scan.phase == .finished)
        #expect(queue.enqueued.count == 1)
        #expect(queue.documents.first??.title == "Diploma")
    }

    @Test func aLetterScanNeverAsksTheForm() async {
        let queue = FakeUploadQueue()
        let scan = ScanFlowModel(workspaceID: UUID(), uploads: queue, recognizer: ScanFlowModelTests.Recognizer())
        await scan.process([ScanFlowModelTests().image()])

        await scan.save()

        #expect(!scan.showsForm)
        #expect(queue.documents == [nil])
    }
}
