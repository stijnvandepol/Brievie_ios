@testable import BrievieCore
import Foundation
import Testing

/// Proposals the server found in the letter's text without AI (host PR #146): `proposed_from_text` on a list
/// entry. Optional in the contract: an older server leaves it out, which reads as false.
@Suite struct LiveBrievieServerPlainReadingTests {
    private let server = LiveBrievieServer(configuration: StubURLProtocol.configuration)

    private static let summaryJSON = """
        "id":"d6311302-19ae-4d0b-ab51-a3bdde16e78a","client_id":"0b7f6b0e-6a5d-4c59-9d0e-0d6a3c3b9a11",
        "page_count":1,"created_at":"2026-11-14T10:00:00Z","sender":"","document_type":"",
        "status":"needs_review","letter_date":null,"proposed_sender":"Wonen Voorbeeld"
        """

    private func scope(_ url: URL) -> DocumentScope {
        DocumentScope(url: url, trust: ServerTrust(caCertificateDER: nil), token: "tok", workspaceID: UUID())
    }

    @Test func aListEntryTellsWhenItsProposalsWereFoundInTheText() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: """
            [{\(Self.summaryJSON),"proposed_from_text":true},{\(Self.summaryJSON),"proposed_from_text":false}]
            """))

        let documents = try await server.documents(in: scope(url))

        #expect(documents.map(\.proposedFromText) == [true, false])
        #expect(documents.map(\.proposedSender) == ["Wonen Voorbeeld", "Wonen Voorbeeld"])
    }

    @Test func anOlderServerWithoutTheFieldReadsAsFalse() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: "[{\(Self.summaryJSON)}]"))

        let document = try #require(try await server.documents(in: scope(url)).first)

        #expect(!document.proposedFromText)
    }
}
