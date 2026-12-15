import BrievieCore
@testable import FeatureDocuments
import Foundation
import Testing

/// "Wie kan dit zien?": the private mark with its readers, "Privé maken" and "Niet meer privé" with the web's rules.
@MainActor
@Suite struct ConfirmedPrivacyTests {
    private static let url = URL(string: "https://brievie.local") ?? URL(fileURLWithPath: "/")
    nonisolated private static let shared = UUID()
    private let store = ConnectionStore(secrets: InMemorySecretStore())
    private let server = FakeDocumentServer { _, id in DocumentFixtures.detail(id: id, status: .done) }

    nonisolated private static func detail(isPrivate: Bool, readers: [String] = [], canMakePublic: Bool = false)
        -> DocumentDetail {
        var summary = DocumentFixtures.summary(status: .done, sender: "Gemeente")
        summary.archive = DocumentArchiveFields(isPrivate: isPrivate, readerNames: readers)
        return DocumentDetail(
            summary: summary, failureCode: "", summaryText: "", summaryByAI: false, pageTexts: [], proposals: [],
            tasks: [], canMakePublic: canMakePublic, sharedUserIDs: [shared]
        )
    }

    private func model(_ detail: DocumentDetail, canEdit: Bool = true) throws -> ConfirmedDocumentModel {
        let connection = ServerConnection(urls: [Self.url], caCertificateDER: nil, deviceID: UUID(), userName: "J")
        try store.save(connection, token: "tok")
        return ConfirmedDocumentModel(
            detail: detail, persons: DocumentFixtures.persons, labels: DocumentFixtures.labels,
            documents: WorkspaceDocuments(workspaceID: UUID(), connection: connection, store: store, server: server),
            canEdit: canEdit, onRevoked: {}, onMissingPairing: {}
        )
    }

    @Test func aPrivateLetterNamesItsReaders() throws {
        #expect(ConfirmedDocumentModel.privateSentence([]) == DocumentStrings.privacyPrivate)
        #expect(ConfirmedDocumentModel.privateSentence(["Jij"]) == "Privé voor Jij")
        #expect(ConfirmedDocumentModel.privateSentence(["je dochter", "Jij"]) == "Privé voor je dochter en Jij")
        #expect(ConfirmedDocumentModel.privateSentence(["A", "B", "C"]) == "Privé voor A, B en C")
        #expect(try model(Self.detail(isPrivate: false)).privacyLine == nil)
        #expect(try model(Self.detail(isPrivate: true, readers: ["Jij"])).privacyLine == "Privé voor Jij")
    }

    @Test func anOlderServerShowsNoPrivacy() throws {
        var detail = Self.detail(isPrivate: false)
        var summary = detail.summary
        summary.archive = DocumentArchiveFields(knowsVisibility: false)
        detail = DocumentDetail(
            summary: summary, failureCode: "", summaryText: "", summaryByAI: false, pageTexts: [], proposals: [],
            tasks: []
        )
        let model = try model(detail)

        #expect(!model.showsPrivacy)
        #expect(!model.canMakePrivate)
    }

    @Test func whoMayChangeIt() throws {
        let open = try model(Self.detail(isPrivate: false))
        #expect(open.canMakePrivate)
        #expect(!open.canMakePublic)

        let privateNotAddressed = try model(Self.detail(isPrivate: true))
        #expect(!privateNotAddressed.canMakePrivate)
        #expect(!privateNotAddressed.canMakePublic)

        let privateAddressed = try model(Self.detail(isPrivate: true, canMakePublic: true))
        #expect(privateAddressed.canMakePublic)

        let viewer = try model(Self.detail(isPrivate: false), canEdit: false)
        #expect(!viewer.canMakePrivate)
        viewer.askPrivacy(.makePrivate)
        #expect(viewer.privacyQuestion == nil)
    }

    @Test func makingPrivateKeepsTheSharesAndLoadsTheLetterAgain() async throws {
        let model = try model(Self.detail(isPrivate: false))
        let id = model.detail.summary.id
        server.onDetail { _, _ in Self.detail(isPrivate: true, readers: ["Jij"]) }

        model.askPrivacy(.makePrivate)
        #expect(model.privacyQuestion == .makePrivate)
        await model.answerPrivacy()

        #expect(server.calls.contains(.setVisibility(Self.url, id, isPrivate: true, [Self.shared])))
        #expect(model.privacyQuestion == nil)
        #expect(model.privacyLine == "Privé voor Jij")
        #expect(model.privacyError == nil)
    }

    @Test func theAnswerHoldsWhenTheDialogAlreadyClearedTheQuestion() async throws {
        let model = try model(Self.detail(isPrivate: false))
        let id = model.detail.summary.id
        server.onDetail { _, _ in Self.detail(isPrivate: true, readers: ["Jij"]) }

        model.askPrivacy(.makePrivate)
        // A tap on a button of the dialog closes it first: the question is gone when the answer is sent.
        model.privacyQuestion = nil
        await model.answerPrivacy(.makePrivate)

        #expect(server.calls.contains(.setVisibility(Self.url, id, isPrivate: true, [Self.shared])))
        #expect(model.privacyLine == "Privé voor Jij")
    }

    @Test func notMeerPriveRefusedSaysWhoMay() async throws {
        let model = try model(Self.detail(isPrivate: true, canMakePublic: true))
        server.onSetVisibility { _, _, _, _ in throw ServerError.other("cannot_make_public") }

        model.askPrivacy(.makePublic)
        await model.answerPrivacy()

        #expect(model.privacyError == DocumentStrings.privacyErrorCannotMakePublic)
        #expect(model.isPrivate)
    }

    @Test func losingSightOfTheLetterSaysSo() async throws {
        let model = try model(Self.detail(isPrivate: true, canMakePublic: true))
        server.onSetVisibility { _, _, _, _ in
            DocumentVisibility(isPrivate: false, readerNames: [], sharedUserIDs: [], canRead: false)
        }

        model.askPrivacy(.makePublic)
        await model.answerPrivacy()

        #expect(model.privacyError == DocumentStrings.privacyGone)
    }
}
