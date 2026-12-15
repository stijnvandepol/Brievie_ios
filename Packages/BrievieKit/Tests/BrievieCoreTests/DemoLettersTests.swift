@testable import BrievieCore
import Foundation
import Testing

/// What the demo's screens read from its letters: the review versus the confirmed screen, "Privé maken", the
/// menu's numbers and the search snippets.
@MainActor
@Suite struct DemoLettersTests {
    private func make() throws -> WorkspaceDocuments {
        let session = try DemoSession(now: DemoSessionTests.now, timeZone: DemoSessionTests.utc)
        return WorkspaceDocuments(
            workspaceID: DemoDocumentServer.workspaceID, connection: session.connection, store: session.store,
            server: session.documents
        )
    }

    private func taxID() -> UUID { DemoDataset.taxLetterID }

    @Test func aLetterWaitingForACheckOpensAsAReviewAndAConfirmedOneAsDone() async throws {
        let documents = try make()

        let waiting = try await documents.detail(taxID())
        let confirmed = try await documents.detail(DemoDataset.doctorLetterID)

        // The screen picks the review (sender field, "Brief bevestigen") from this status, as with a real server.
        #expect(waiting.summary.status == .needsReview)
        #expect(confirmed.summary.status == .done)
    }

    @Test func makingALetterPrivateIsRememberedAndCanBeUndone() async throws {
        let documents = try make()
        let id = DemoDataset.doctorLetterID

        let answer = try await documents.setVisibility(id, isPrivate: true, sharedUserIDs: [])
        let detail = try await documents.detail(id)

        #expect(answer.isPrivate)
        #expect(detail.summary.archive.isPrivate)
        #expect(detail.canMakePublic)

        _ = try await documents.setVisibility(id, isPrivate: false, sharedUserIDs: [])
        let again = try await documents.detail(id)
        #expect(!again.summary.archive.isPrivate)
    }

    @Test func theMenuCountFollowsATickedTask() async throws {
        let documents = try make()
        let task = try #require(try await documents.openTasks().first)

        #expect(try await documents.menuCounts().myTasks == 1)
        _ = try await documents.completeTask(task.id)

        #expect(try await documents.menuCounts().myTasks == 0)
    }

    @Test func searchSnippetsStartAndEndOnWholeWords() throws {
        let text = "Fiscaal Servicecentrum Datum 11 december 2026 Aanslag inkomstenbelasting U moet betalen. "
            + "Betaal dit bedrag vóór 24 december 2026. Bent u het er niet mee eens? Maak dan bezwaar."
        let hit = try #require(text.range(of: "bedrag"))

        let parts = DemoDocumentServer.snippet(of: text, around: hit)
        let before = parts[0].text
        let after = parts[2].text

        #expect(parts[1].text == "bedrag")
        #expect(parts[1].isHit)
        #expect(before.hasPrefix("…"))
        #expect(!before.hasPrefix("…ecember") && !before.contains("nkomst"))
        #expect(after.hasSuffix("…"))
        for word in (before + after).replacingOccurrences(of: "…", with: " ").split(separator: " ") {
            #expect(text.contains(word))
        }
        // The words next to the hit stay; a cut never splits one.
        #expect(before.hasSuffix("Betaal dit "))
        #expect(after.hasPrefix(" vóór 24"))
    }

    @Test func aHitNearTheEdgesNeedsNoCutMarks() throws {
        let text = "Kort stuk tekst"
        let hit = try #require(text.range(of: "stuk"))

        let parts = DemoDocumentServer.snippet(of: text, around: hit)

        #expect(parts.map(\.text) == ["Kort ", "stuk", " tekst"])
    }
}
