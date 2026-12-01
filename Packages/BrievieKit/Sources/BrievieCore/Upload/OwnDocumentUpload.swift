import BrievieScan
import Foundation

/// "Dit document bewaren": what an own document carries in its upload (`kind = document`). The server checks
/// it again; a letter's upload has none of it. Written into the upload body when the scan is queued, so a
/// retry after a lost answer sends exactly the same and finds the same document (`client_id`).
public struct OwnDocumentUpload: Equatable, Sendable {
    public var title: String
    /// One of `OwnDocumentType.all`.
    public var documentType: String
    /// "Datum".
    public var documentDate: CalendarDate?
    /// "Van wie".
    public var personIDs: [UUID]
    public var labelIDs: [UUID]
    /// "Geldig tot", with "Herinner me ... vooraf".
    public var expiresOn: CalendarDate?
    public var remindDays: Int
    /// "Bewaren tot".
    public var retainUntil: CalendarDate?
    /// "Alleen voor deze persoon".
    public var isPrivate: Bool

    public init(
        title: String, documentType: String, documentDate: CalendarDate?, personIDs: [UUID], labelIDs: [UUID] = [],
        expiresOn: CalendarDate? = nil, remindDays: Int = 30, retainUntil: CalendarDate? = nil, isPrivate: Bool
    ) {
        self.title = title
        self.documentType = documentType
        self.documentDate = documentDate
        self.personIDs = personIDs
        self.labelIDs = labelIDs
        self.expiresOn = expiresOn
        self.remindDays = remindDays
        self.retainUntil = retainUntil
        self.isPrivate = isPrivate
    }
}

public extension UploadQueue {
    /// For queues that predate own documents (the test queues): an own document is never sent as a letter.
    func enqueue(
        pages: [ScannedPage], workspaceID: UUID, document: OwnDocumentUpload?
    ) async throws(UploadQueueError) -> UploadItem {
        guard document == nil else { throw .writeFailed }
        return try await enqueue(pages: pages, workspaceID: workspaceID)
    }
}
