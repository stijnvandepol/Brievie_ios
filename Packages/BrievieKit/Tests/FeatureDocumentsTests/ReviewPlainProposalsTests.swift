import BrievieCore
@testable import FeatureDocuments
import Foundation
import Testing

/// Proposals the server found in the letter's text without an AI service (provider "plain") are not labelled
/// as AI; AI proposals keep the AI note (spec 14).
@MainActor
@Suite struct ReviewPlainProposalsTests {
    nonisolated private static func plain(_ field: String, _ value: String, quote: String) -> Proposal {
        Proposal(
            field: field, group: 0, value: value, quote: quote, confidence: Decimal(string: "0.5") ?? 0,
            needsAttention: false, provider: "plain", model: ""
        )
    }

    nonisolated private static let plainProposals = [
        plain("sender", "Belastingdienst", quote: "Belastingdienst"),
        plain("letter_date", "2026-11-03", quote: "Datum: 3 november 2026")
    ]

    @Test func plainProposalsShowTheTextWording() async throws {
        let harness = ReviewHarness()
        harness.answer { id in DocumentFixtures.detail(id: id, proposals: Self.plainProposals) }
        let model = try harness.model()

        await model.load()

        #expect(model.draft.proposalSource == .text)
        #expect(!model.draft.isFromAI)
        #expect(model.draft.proposalSource.note == DocumentStrings.textProposalsNote)
        #expect(
            model.draft.proposalSource.note == "Gevonden in de tekst. Controleer of het klopt voordat je bevestigt."
        )
        #expect(model.draft.sender == "Belastingdienst")
        #expect(model.draft.letterDate == CalendarDate(year: 2026, month: 11, day: 3))
    }

    @Test func aiProposalsKeepTheAIWording() async throws {
        let model = try ReviewHarness().model()

        await model.load()

        #expect(model.draft.proposalSource == .ai)
        #expect(model.draft.isFromAI)
        #expect(model.draft.proposalSource.note == DocumentStrings.aiProposalsNote)
        #expect(model.draft.proposalSource.note == "Ingevuld door AI. Controleer of het klopt voordat je bevestigt.")
    }

    @Test func oneAIProposalAmongPlainOnesKeepsTheAIWording() {
        let mixed = Self.plainProposals + [DocumentFixtures.proposal("document_type", "assessment")]

        #expect(ProposalSource(mixed) == .ai)
    }

    @Test func noProposalsShowNoNote() {
        #expect(ProposalSource([]) == .none)
        #expect(ProposalSource([]).note == nil)
    }

    @Test func theTextNoteIsInTheCatalogInDutchAndEnglish() throws {
        let key = "review.text.note"
        let dutch = try CatalogParity.dutchValue(forKey: key, target: "FeatureDocuments")
        #expect(dutch == DocumentStrings.textProposalsNote)
        #expect(
            try Self.englishValue(forKey: key) == "Found in the text. Check that it's right before you confirm."
        )
    }

    private static func englishValue(forKey key: String, sourceFile: String = #filePath) throws -> String? {
        var url = URL(fileURLWithPath: sourceFile)
        for _ in 0..<3 { url.deleteLastPathComponent() }
        url.append(path: "Sources/FeatureDocuments/Resources/Localizable.xcstrings")
        let object = try JSONSerialization.jsonObject(with: Data(contentsOf: url))
        let strings = (object as? [String: Any])?["strings"] as? [String: Any]
        let english = ((strings?[key] as? [String: Any])?["localizations"] as? [String: Any])?["en"] as? [String: Any]
        return (english?["stringUnit"] as? [String: Any])?["value"] as? String
    }
}
