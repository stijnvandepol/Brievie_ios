import Foundation

/// What a document is (host archive plan, "Soort"). Set by the server when it is made, never changed.
/// A server before the archive does not send it: that is a letter.
public enum DocumentKind: String, Equatable, Sendable, CaseIterable {
    /// Post: reviewed, may have tasks.
    case letter
    /// An own document for the archive (a passport, a policy): no review, no tasks.
    case document

    public init(api: String?) {
        self = Self(rawValue: api ?? "") ?? .letter
    }
}

/// The archive fields of a document and who may read it. Every one is optional in the contract: a server
/// before the archive or before "Wie ziet wat" leaves them out, which reads as a letter visible to everyone.
public struct DocumentArchiveFields: Equatable, Sendable {
    public var kind: DocumentKind
    /// The name of an own document ("Paspoort"); empty for a letter.
    public var title: String
    /// "Geldig tot".
    public var expiresOn: CalendarDate?
    /// "Herinner me ... vooraf": days before `expiresOn` the reminder task appears.
    public var remindDays: Int
    /// "Bewaren tot": a permanent delete is refused before this date.
    public var retainUntil: CalendarDate?
    /// "Privé" (`visibility = restricted`): only the named readers may open it.
    public var isPrivate: Bool
    /// Who may read a private letter, as the server names them (empty when it is not private).
    public var readerNames: [String]
    /// The server said whether the letter is private (one before "Wie ziet wat" does not: nothing to show or change).
    public var knowsVisibility: Bool

    public init(
        kind: DocumentKind = .letter, title: String = "", expiresOn: CalendarDate? = nil, remindDays: Int = 30,
        retainUntil: CalendarDate? = nil, isPrivate: Bool = false, readerNames: [String] = [],
        knowsVisibility: Bool = true
    ) {
        self.kind = kind
        self.title = title
        self.expiresOn = expiresOn
        self.remindDays = remindDays
        self.retainUntil = retainUntil
        self.isPrivate = isPrivate
        self.readerNames = readerNames
        self.knowsVisibility = knowsVisibility
    }

    /// "Verlopen": the end date has passed on `today`.
    public func isExpired(on today: CalendarDate) -> Bool {
        guard let expiresOn else { return false }
        return expiresOn < today
    }
}

/// The types an own document may have (`DOCUMENT_TYPES` on the server), in the web's order.
public enum OwnDocumentType {
    public static let all = [
        "identity", "diploma", "warranty", "tax_return", "medical", "contract", "policy", "payslip",
        "annual_statement", "receipt", "information", "other"
    ]
    /// The sensitive types: "Alleen voor deze persoon" starts switched on for them.
    public static let sensitive: Set<String> = ["identity", "medical", "payslip", "tax_return"]
    /// "Herinner me ... vooraf": the lead times the server accepts.
    public static let remindDayChoices = [7, 30, 60, 90]
}

/// The filters of "Archief" (`listArchive`); together they all apply. Empty means no filter.
public struct ArchiveFilter: Equatable, Sendable {
    public var kind: DocumentKind?
    public var documentType: String
    public var personID: UUID?
    public var sender: String
    public var year: Int?
    public var labelID: UUID?
    /// "Loopt af": documents whose end date is near or past.
    public var expiring: Bool

    public init(
        kind: DocumentKind? = nil, documentType: String = "", personID: UUID? = nil, sender: String = "",
        year: Int? = nil, labelID: UUID? = nil, expiring: Bool = false
    ) {
        self.kind = kind
        self.documentType = documentType
        self.personID = personID
        self.sender = sender
        self.year = year
        self.labelID = labelID
        self.expiring = expiring
    }

    public var isEmpty: Bool { self == ArchiveFilter() }

    /// How many filters are on (for the button's badge).
    public var count: Int {
        [
            kind != nil, !documentType.isEmpty, personID != nil, !sender.isEmpty, year != nil, labelID != nil,
            expiring
        ].filter(\.self).count
    }
}

/// One value of a filter with how many documents the member may see have it.
public struct ArchiveFacet: Equatable, Sendable, Hashable {
    public let value: String
    public let count: Int

    public init(value: String, count: Int) {
        self.value = value
        self.count = count
    }
}

/// The values the archive's filters offer, counted over what the member may see.
public struct ArchiveFacets: Equatable, Sendable {
    public let kinds: [ArchiveFacet]
    public let types: [ArchiveFacet]
    public let senders: [ArchiveFacet]
    public let years: [ArchiveFacet]

    public init(
        kinds: [ArchiveFacet] = [], types: [ArchiveFacet] = [], senders: [ArchiveFacet] = [],
        years: [ArchiveFacet] = []
    ) {
        self.kinds = kinds
        self.types = types
        self.senders = senders
        self.years = years
    }
}

/// A change to an own document's details (`updateDocumentDetails`). `nil` leaves a field as it is; clearing a
/// date is its own flag, so `nil` never means two things.
public struct DocumentDetailsChange: Equatable, Sendable {
    public var title: String?
    public var documentType: String?
    public var documentDate: CalendarDate?
    public var expiresOn: CalendarDate?
    public var clearExpiresOn: Bool
    public var remindDays: Int?
    public var retainUntil: CalendarDate?
    public var clearRetainUntil: Bool

    public init(
        title: String? = nil, documentType: String? = nil, documentDate: CalendarDate? = nil,
        expiresOn: CalendarDate? = nil, clearExpiresOn: Bool = false, remindDays: Int? = nil,
        retainUntil: CalendarDate? = nil, clearRetainUntil: Bool = false
    ) {
        self.title = title
        self.documentType = documentType
        self.documentDate = documentDate
        self.expiresOn = expiresOn
        self.clearExpiresOn = clearExpiresOn
        self.remindDays = remindDays
        self.retainUntil = retainUntil
        self.clearRetainUntil = clearRetainUntil
    }
}

/// Who may read a letter after "Privé maken" or "Niet meer privé" (`setDocumentVisibility`).
public struct DocumentVisibility: Equatable, Sendable {
    public let isPrivate: Bool
    public let readerNames: [String]
    public let sharedUserIDs: [UUID]
    /// False when the caller can no longer read the letter (they took their own share away).
    public let canRead: Bool

    public init(isPrivate: Bool, readerNames: [String], sharedUserIDs: [UUID], canRead: Bool) {
        self.isPrivate = isPrivate
        self.readerNames = readerNames
        self.sharedUserIDs = sharedUserIDs
        self.canRead = canRead
    }
}

/// Defaults for servers that predate the archive and private letters, and for the test servers.
public extension DocumentServer {
    func archive(filter: ArchiveFilter, in scope: DocumentScope) async throws -> [DocumentSummary] {
        throw ServerError.other("http_404")
    }

    func archiveFacets(in scope: DocumentScope) async throws -> ArchiveFacets {
        throw ServerError.other("http_404")
    }

    func updateDetails(
        _ id: UUID, change: DocumentDetailsChange, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        throw ServerError.other("http_404")
    }

    func setVisibility(
        _ id: UUID, isPrivate: Bool, sharedUserIDs: [UUID], in scope: DocumentScope
    ) async throws -> DocumentVisibility {
        throw ServerError.other("http_404")
    }
}
