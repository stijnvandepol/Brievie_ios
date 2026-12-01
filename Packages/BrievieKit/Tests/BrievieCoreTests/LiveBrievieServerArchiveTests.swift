@testable import BrievieCore
import Foundation
import Testing

/// The archive and private-letter calls of `LiveBrievieServer` against `StubURLProtocol`, and the new fields of
/// a document (optional: an older server leaves them out).
@Suite struct LiveBrievieServerArchiveTests {
    private let server = LiveBrievieServer(configuration: StubURLProtocol.configuration)
    private static let workspaceID = UUID(uuidString: "71673A98-9DD7-4023-A848-FEA48B8AA912") ?? UUID()
    private static let documentID = UUID(uuidString: "D6311302-19AE-4D0B-AB51-A3BDDE16E78A") ?? UUID()
    private static let personID = UUID(uuidString: "5A1C2E3F-4B5D-4E6F-8A9B-0C1D2E3F4A5B") ?? UUID()
    private static let base = "/api/v1/workspaces/71673a98-9dd7-4023-a848-fea48b8aa912/documents"

    private static let summaryJSON = """
        "id":"d6311302-19ae-4d0b-ab51-a3bdde16e78a","client_id":"0b7f6b0e-6a5d-4c59-9d0e-0d6a3c3b9a11",
        "status":"done","page_count":1,"created_at":"2026-11-14T10:00:00Z","sender":"",
        "document_type":"identity","letter_date":"2026-11-03"
        """

    private static let ownDocumentFields = """
        "kind":"document","title":"Paspoort","expires_on":"2031-03-12","remind_days":60,
        "retain_until":"2032-01-01","visibility":"restricted","reader_names":["je dochter","Jij"]
        """

    private static let detailRest = """
        "failure_code":"","summary":"","summary_by_ai":false,"pages":[],"proposals":[],"tasks":[]
        """

    private func scope(_ url: URL) -> DocumentScope {
        DocumentScope(
            url: url, trust: ServerTrust(caCertificateDER: nil), token: "tok", workspaceID: Self.workspaceID
        )
    }

    private func json(_ request: URLRequest) throws -> [String: Any] {
        let body = try #require(request.httpBody)
        return try #require(try JSONSerialization.jsonObject(with: body) as? [String: Any])
    }

    @Test func anOldPayloadIsALetterVisibleToEveryone() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: "[{\(Self.summaryJSON)}]"))

        let list = try await server.documents(in: scope(url), filter: .all)

        let archive = try #require(list.first).archive
        #expect(archive == DocumentArchiveFields(knowsVisibility: false))
        #expect(archive.kind == .letter)
        #expect(!archive.isPrivate)
        #expect(archive.remindDays == 30)
    }

    @Test func anOwnDocumentDecodesItsArchiveFields() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: """
            {\(Self.summaryJSON),\(Self.ownDocumentFields),\(Self.detailRest),
             "can_make_public":true,"shared_user_ids":["5a1c2e3f-4b5d-4e6f-8a9b-0c1d2e3f4a5b"]}
            """))

        let detail = try await server.document(Self.documentID, in: scope(url))

        let archive = detail.summary.archive
        #expect(detail.summary.isOwnDocument)
        #expect(archive.title == "Paspoort")
        #expect(archive.expiresOn == CalendarDate(year: 2031, month: 3, day: 12))
        #expect(archive.remindDays == 60)
        #expect(archive.retainUntil == CalendarDate(year: 2032, month: 1, day: 1))
        #expect(archive.isPrivate)
        #expect(archive.readerNames == ["je dochter", "Jij"])
        #expect(detail.canMakePublic)
        #expect(detail.sharedUserIDs == [Self.personID])
    }

    @Test func anUnknownKindIsALetter() {
        #expect(DocumentKind(api: "folder") == .letter)
        #expect(DocumentKind(api: nil) == .letter)
        #expect(DocumentKind(api: "document") == .document)
    }

    @Test func readerNamesOfALetterThatIsNotPrivateAreIgnored() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: """
            [{\(Self.summaryJSON),"visibility":"workspace","reader_names":["Iemand"]}]
            """))

        let list = try await server.documents(in: scope(url), filter: .all)

        #expect(try #require(list.first).archive.readerNames.isEmpty)
    }

    @Test func archivePostsTheFiltersInTheBody() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: """
            [{\(Self.summaryJSON),\(Self.ownDocumentFields)}]
            """))
        let filter = ArchiveFilter(
            kind: .document, documentType: "identity", personID: Self.personID, sender: "Gemeente", year: 2026,
            expiring: true
        )

        let list = try await server.archive(filter: filter, in: scope(url))

        #expect(list.map(\.archive.title) == ["Paspoort"])
        let request = try #require(StubURLProtocol.requests(to: url).first)
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "\(Self.base)/archive")
        // The sender is never in the URL.
        #expect(request.url?.query() == nil)
        let body = try json(request)
        #expect(body["kind"] as? String == "document")
        #expect(body["document_type"] as? String == "identity")
        #expect(body["person_id"] as? String == "5a1c2e3f-4b5d-4e6f-8a9b-0c1d2e3f4a5b")
        #expect(body["sender"] as? String == "Gemeente")
        #expect(body["year"] as? Int == 2026)
        #expect(body["expiring"] as? Bool == true)
        #expect(body["label_id"] == nil)
    }

    @Test func anEmptyArchiveFilterSendsAnEmptyBody() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: "[]"))

        _ = try await server.archive(filter: ArchiveFilter(), in: scope(url))

        let request = try #require(StubURLProtocol.requests(to: url).first)
        #expect(try json(request).isEmpty)
    }

    @Test func archiveFacetsDecode() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: """
            {"kinds":[{"value":"letter","count":12},{"value":"document","count":3}],
             "types":[{"value":"identity","count":2}],"senders":[],"years":[{"value":"2026","count":15}]}
            """))

        let facets = try await server.archiveFacets(in: scope(url))

        #expect(facets.kinds == [ArchiveFacet(value: "letter", count: 12), ArchiveFacet(value: "document", count: 3)])
        #expect(facets.types == [ArchiveFacet(value: "identity", count: 2)])
        #expect(facets.senders.isEmpty)
        #expect(facets.years == [ArchiveFacet(value: "2026", count: 15)])
        let request = try #require(StubURLProtocol.requests(to: url).first)
        #expect(request.url?.path() == "\(Self.base)/archive-facets")
    }

    @Test func updateDetailsSendsOnlyWhatChangesAndClearsWithAFlag() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: """
            {\(Self.summaryJSON),\(Self.ownDocumentFields),\(Self.detailRest)}
            """))
        let change = DocumentDetailsChange(
            title: "Paspoort", expiresOn: CalendarDate(year: 2030, month: 1, day: 1), clearExpiresOn: true,
            remindDays: 90
        )

        _ = try await server.updateDetails(Self.documentID, change: change, in: scope(url))

        let request = try #require(StubURLProtocol.requests(to: url).first)
        #expect(request.httpMethod == "PATCH")
        #expect(request.url?.path() == "\(Self.base)/d6311302-19ae-4d0b-ab51-a3bdde16e78a/details")
        let body = try json(request)
        #expect(body["title"] as? String == "Paspoort")
        #expect(body["clear_expires_on"] as? Bool == true)
        #expect(body["expires_on"] == nil)
        #expect(body["remind_days"] as? Int == 90)
        #expect(body["document_type"] == nil)
        #expect(body["retain_until"] == nil)
    }

    @Test func setVisibilityPutsRestrictedWithTheShares() async throws {
        let url = try StubURLProtocol.serve(.response(status: 200, json: """
            {"visibility":"restricted","reader_names":["Jij"],"shared_user_ids":[],"can_read":true}
            """))

        let answer = try await server.setVisibility(
            Self.documentID, isPrivate: true, sharedUserIDs: [Self.personID], in: scope(url)
        )

        #expect(answer == DocumentVisibility(isPrivate: true, readerNames: ["Jij"], sharedUserIDs: [], canRead: true))
        let request = try #require(StubURLProtocol.requests(to: url).first)
        #expect(request.httpMethod == "PUT")
        #expect(request.url?.path() == "\(Self.base)/d6311302-19ae-4d0b-ab51-a3bdde16e78a/visibility")
        let body = try json(request)
        #expect(body["visibility"] as? String == "restricted")
        #expect(body["shared_user_ids"] as? [String] == ["5a1c2e3f-4b5d-4e6f-8a9b-0c1d2e3f4a5b"])
    }

    @Test func cannotMakePublicReachesTheScreenAsItsOwnError() async throws {
        let url = try StubURLProtocol.serve(.response(status: 403, json: """
            {"code":"cannot_make_public","message":"Dat kan niet."}
            """))
        let store = ConnectionStore(secrets: InMemorySecretStore())
        let connection = ServerConnection(urls: [url], caCertificateDER: nil, deviceID: UUID(), userName: "Jij")
        try store.save(connection, token: "tok")
        let documents = WorkspaceDocuments(
            workspaceID: Self.workspaceID, connection: connection, store: store, server: server
        )

        await #expect(throws: DocumentsError.cannotMakePublic) {
            try await documents.setVisibility(Self.documentID, isPrivate: false, sharedUserIDs: [])
        }
    }

    @Test func anOlderServerWithoutTheArchiveIsNotSupported() async throws {
        let url = try StubURLProtocol.serve(.response(status: 404, json: #"{"detail":"Not Found"}"#))
        let store = ConnectionStore(secrets: InMemorySecretStore())
        let connection = ServerConnection(urls: [url], caCertificateDER: nil, deviceID: UUID(), userName: "Jij")
        try store.save(connection, token: "tok")
        let documents = WorkspaceDocuments(
            workspaceID: Self.workspaceID, connection: connection, store: store, server: server
        )

        await #expect(throws: DocumentsError.notSupported) {
            try await documents.archive(filter: ArchiveFilter())
        }
    }

    @Test func expiredIsJudgedOnTheCalendarDay() {
        let fields = DocumentArchiveFields(expiresOn: CalendarDate(year: 2026, month: 12, day: 1))
        #expect(!fields.isExpired(on: CalendarDate(year: 2026, month: 12, day: 1)))
        #expect(fields.isExpired(on: CalendarDate(year: 2026, month: 12, day: 2)))
        #expect(!DocumentArchiveFields().isExpired(on: CalendarDate(year: 2026, month: 12, day: 2)))
    }
}
