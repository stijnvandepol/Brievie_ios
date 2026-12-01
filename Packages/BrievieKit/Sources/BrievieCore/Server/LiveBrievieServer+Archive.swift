import BrievieAPI
import Foundation

/// The archive (host archive plan) and private letters ("Wie ziet wat"). A server before them answers 404
/// without a Brievie code (`http_404`, read as "not supported"). Generated types stay in this file.
extension LiveBrievieServer {
    public func archive(filter: ArchiveFilter, in scope: DocumentScope) async throws -> [DocumentSummary] {
        try await withClient(scope.url, trust: scope.trust, token: scope.token) { client in
            let output = try await client.listArchive(
                path: .init(workspaceId: scope.workspaceID.apiString),
                body: .json(Components.Schemas.ArchiveListIn(filter: filter))
            )
            switch output {
            case let .ok(response):
                var documents: [DocumentSummary] = []
                for summary in try response.body.json {
                    documents.append(try DocumentSummary(summary: summary))
                }
                return documents
            case let .badRequest(response):
                throw ServerError(status: 400, code: try? response.body.json.code)
            case let .unauthorized(response):
                throw ServerError(status: 401, code: try? response.body.json.code)
            case let .forbidden(response):
                throw ServerError(status: 403, code: try? response.body.json.code)
            case let .notFound(response):
                throw ServerError(status: 404, code: try? response.body.json.code)
            case let .contentTooLarge(response):
                throw ServerError(status: 413, code: try? response.body.json.code)
            case let .unsupportedMediaType(response):
                throw ServerError(status: 415, code: try? response.body.json.code)
            case let .unprocessableContent(response):
                throw ServerError(status: 422, code: try? response.body.json.code)
            case let .undocumented(status, _):
                throw ServerError(status: status, code: nil)
            }
        }
    }

    public func archiveFacets(in scope: DocumentScope) async throws -> ArchiveFacets {
        try await withClient(scope.url, trust: scope.trust, token: scope.token) { client in
            let output = try await client.getArchiveFacets(path: .init(workspaceId: scope.workspaceID.apiString))
            switch output {
            case let .ok(response):
                let facets = try response.body.json
                func map(_ list: [Components.Schemas.FacetOut]?) -> [ArchiveFacet] {
                    (list ?? []).map { ArchiveFacet(value: $0.value, count: $0.count) }
                }
                return ArchiveFacets(
                    kinds: map(facets.kinds), types: map(facets.types), senders: map(facets.senders),
                    years: map(facets.years)
                )
            case let .unauthorized(response):
                throw ServerError(status: 401, code: try? response.body.json.code)
            case let .notFound(response):
                throw ServerError(status: 404, code: try? response.body.json.code)
            case let .undocumented(status, _):
                throw ServerError(status: status, code: nil)
            }
        }
    }

    public func updateDetails(
        _ id: UUID, change: DocumentDetailsChange, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        try await withClient(scope.url, trust: scope.trust, token: scope.token) { client in
            let output = try await client.updateDocumentDetails(
                path: .init(workspaceId: scope.workspaceID.apiString, documentId: id.apiString),
                body: .json(Components.Schemas.DocumentDetailsIn(change: change))
            )
            switch output {
            case let .ok(response):
                return try DocumentDetail(document: response.body.json)
            case let .badRequest(response):
                throw ServerError(status: 400, code: try? response.body.json.code)
            case let .unauthorized(response):
                throw ServerError(status: 401, code: try? response.body.json.code)
            case let .forbidden(response):
                throw ServerError(status: 403, code: try? response.body.json.code)
            case let .notFound(response):
                throw ServerError(status: 404, code: try? response.body.json.code)
            case let .contentTooLarge(response):
                throw ServerError(status: 413, code: try? response.body.json.code)
            case let .unsupportedMediaType(response):
                throw ServerError(status: 415, code: try? response.body.json.code)
            case let .unprocessableContent(response):
                throw ServerError(status: 422, code: try? response.body.json.code)
            case let .undocumented(status, _):
                throw ServerError(status: status, code: nil)
            }
        }
    }

    public func setVisibility(
        _ id: UUID, isPrivate: Bool, sharedUserIDs: [UUID], in scope: DocumentScope
    ) async throws -> DocumentVisibility {
        try await withClient(scope.url, trust: scope.trust, token: scope.token) { client in
            let output = try await client.setDocumentVisibility(
                path: .init(workspaceId: scope.workspaceID.apiString, documentId: id.apiString),
                body: .json(.init(
                    sharedUserIds: sharedUserIDs.map(\.apiString), visibility: isPrivate ? "restricted" : "workspace"
                ))
            )
            switch output {
            case let .ok(response):
                let answer = try response.body.json
                return DocumentVisibility(
                    isPrivate: answer.visibility == "restricted", readerNames: answer.readerNames ?? [],
                    sharedUserIDs: (answer.sharedUserIds ?? []).compactMap(UUID.init(uuidString:)),
                    canRead: answer.canRead ?? true
                )
            case let .badRequest(response):
                throw ServerError(status: 400, code: try? response.body.json.code)
            case let .unauthorized(response):
                throw ServerError(status: 401, code: try? response.body.json.code)
            case let .forbidden(response):
                throw ServerError(status: 403, code: try? response.body.json.code)
            case let .notFound(response):
                throw ServerError(status: 404, code: try? response.body.json.code)
            case let .conflict(response):
                throw ServerError(status: 409, code: try? response.body.json.code)
            case let .contentTooLarge(response):
                throw ServerError(status: 413, code: try? response.body.json.code)
            case let .unsupportedMediaType(response):
                throw ServerError(status: 415, code: try? response.body.json.code)
            case let .unprocessableContent(response):
                throw ServerError(status: 422, code: try? response.body.json.code)
            case let .undocumented(status, _):
                throw ServerError(status: status, code: nil)
            }
        }
    }
}

private extension Components.Schemas.ArchiveListIn {
    init(filter: ArchiveFilter) {
        self.init(
            documentType: filter.documentType.isEmpty ? nil : filter.documentType,
            expiring: filter.expiring ? true : nil,
            kind: filter.kind?.rawValue,
            labelId: filter.labelID?.apiString,
            personId: filter.personID?.apiString,
            sender: filter.sender.isEmpty ? nil : filter.sender,
            year: filter.year
        )
    }
}

private extension Components.Schemas.DocumentDetailsIn {
    init(change: DocumentDetailsChange) {
        self.init(
            clearExpiresOn: change.clearExpiresOn ? true : nil,
            clearRetainUntil: change.clearRetainUntil ? true : nil,
            documentDate: change.documentDate?.iso,
            documentType: change.documentType,
            expiresOn: change.clearExpiresOn ? nil : change.expiresOn?.iso,
            remindDays: change.remindDays,
            retainUntil: change.clearRetainUntil ? nil : change.retainUntil?.iso,
            title: change.title
        )
    }
}

/// The archive and visibility fields as the contract has them (all optional: an older server leaves them out).
struct ArchiveAPIFields {
    var kind: String?
    var title: String?
    var expiresOn: String?
    var remindDays: Int?
    var retainUntil: String?
    var visibility: String?
    var readerNames: [String]?

    init(
        kind: String? = nil, title: String? = nil, expiresOn: String? = nil, remindDays: Int? = nil,
        retainUntil: String? = nil, visibility: String? = nil, readerNames: [String]? = nil
    ) {
        self.kind = kind
        self.title = title
        self.expiresOn = expiresOn
        self.remindDays = remindDays
        self.retainUntil = retainUntil
        self.visibility = visibility
        self.readerNames = readerNames
    }

    init(_ out: Components.Schemas.DocumentSummaryOut) {
        self.init(
            kind: out.kind, title: out.title, expiresOn: out.expiresOn, remindDays: out.remindDays,
            retainUntil: out.retainUntil, visibility: out.visibility, readerNames: out.readerNames
        )
    }

    init(_ out: Components.Schemas.DocumentOut) {
        self.init(
            kind: out.kind, title: out.title, expiresOn: out.expiresOn, remindDays: out.remindDays,
            retainUntil: out.retainUntil, visibility: out.visibility, readerNames: out.readerNames
        )
    }

    init(_ out: Components.Schemas.DocumentSearchHitOut) {
        self.init(
            kind: out.kind, title: out.title, expiresOn: out.expiresOn, remindDays: out.remindDays,
            retainUntil: out.retainUntil, visibility: out.visibility, readerNames: out.readerNames
        )
    }

    init(_ out: Components.Schemas.LingeringLetterOut) {
        self.init(
            kind: out.kind, title: out.title, expiresOn: out.expiresOn, remindDays: out.remindDays,
            retainUntil: out.retainUntil, visibility: out.visibility, readerNames: out.readerNames
        )
    }

    init(_ out: Components.Schemas.TrashedDocumentOut) {
        self.init(
            kind: out.kind, title: out.title, expiresOn: out.expiresOn, remindDays: out.remindDays,
            retainUntil: out.retainUntil, visibility: out.visibility, readerNames: out.readerNames
        )
    }

    var fields: DocumentArchiveFields {
        let isPrivate = visibility == "restricted"
        return DocumentArchiveFields(
            kind: DocumentKind(api: kind), title: title ?? "", expiresOn: expiresOn.flatMap(CalendarDate.init(iso:)),
            remindDays: remindDays ?? 30, retainUntil: retainUntil.flatMap(CalendarDate.init(iso:)),
            isPrivate: isPrivate, readerNames: isPrivate ? readerNames ?? [] : [], knowsVisibility: visibility != nil
        )
    }
}
