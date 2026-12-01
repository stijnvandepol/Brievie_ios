import BrievieCore
import Foundation

/// An own document's details (host archive plan, `updateDocumentDetails`): title, type, date, "Geldig tot" with
/// its reminder and "Bewaren tot". Only what changed is sent; a date taken away is cleared with its flag.
extension ConfirmedDocumentModel {
    public struct DetailsDraft: Equatable, Sendable {
        public var title: String
        public var documentType: String
        public var documentDate: CalendarDate
        public var hasExpiry: Bool
        public var expiresOn: CalendarDate
        public var remindDays: Int
        public var hasRetention: Bool
        public var retainUntil: CalendarDate
        /// The date the draft started with: a document without a date gets one only when it is changed.
        private let startDate: CalendarDate

        init(_ summary: DocumentSummary, today: CalendarDate) {
            title = summary.archive.title
            documentType = OwnDocumentType.all.contains(summary.documentType) ? summary.documentType : "other"
            documentDate = summary.letterDate ?? today
            hasExpiry = summary.archive.expiresOn != nil
            expiresOn = summary.archive.expiresOn ?? today
            remindDays = summary.archive.remindDays
            hasRetention = summary.archive.retainUntil != nil
            retainUntil = summary.archive.retainUntil ?? today
            startDate = documentDate
        }

        public var canSave: Bool { !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

        /// The change against `summary`: `nil` fields stay as they are.
        func change(from summary: DocumentSummary) -> DocumentDetailsChange {
            let archive = summary.archive
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            var change = DocumentDetailsChange()
            if trimmed != archive.title { change.title = trimmed }
            if documentType != summary.documentType { change.documentType = documentType }
            if documentDate != startDate { change.documentDate = documentDate }
            if hasExpiry, expiresOn != archive.expiresOn { change.expiresOn = expiresOn }
            if !hasExpiry, archive.expiresOn != nil { change.clearExpiresOn = true }
            if hasExpiry, remindDays != archive.remindDays { change.remindDays = remindDays }
            if hasRetention, retainUntil != archive.retainUntil { change.retainUntil = retainUntil }
            if !hasRetention, archive.retainUntil != nil { change.clearRetainUntil = true }
            return change
        }
    }

    public var isOwnDocument: Bool { detail.summary.isOwnDocument }

    /// "Wijzigen" on an own document, for a member.
    public var canEditDetails: Bool { canEdit && isOwnDocument }

    /// "Geldig tot 12 mrt 2031" or "Verlopen"; `nil` without an end date.
    public func expiryLine(today: CalendarDate = CalendarDate(Date(), in: .current)) -> String? {
        let archive = detail.summary.archive
        guard let expiresOn = archive.expiresOn else { return nil }
        return archive.isExpired(on: today)
            ? DocumentStrings.archiveExpired : String(format: DocumentStrings.archiveValidUntil, expiresOn.display)
    }

    /// "Bewaren tot 1 jan 2031"; `nil` without a keep date.
    public var retentionLine: String? {
        detail.summary.archive.retainUntil.map { String(format: DocumentStrings.archiveKeepUntil, $0.display) }
    }

    public func startEditingDetails(today: CalendarDate = CalendarDate(Date(), in: .current)) {
        guard canEditDetails else { return }
        detailsError = nil
        detailsDraft = DetailsDraft(detail.summary, today: today)
    }

    /// Sends what changed; nothing when nothing did. The sheet stays open with the reason when it fails.
    public func saveDetails() async {
        guard let draft = detailsDraft, draft.canSave else { return }
        let change = draft.change(from: detail.summary)
        guard change != DocumentDetailsChange() else {
            detailsDraft = nil
            return
        }
        do {
            show(try await documents.updateDetails(detail.summary.id, change: change))
            detailsDraft = nil
        } catch {
            detailsError = switch error {
            case .invalid: DocumentStrings.detailSaveFailed
            default: DocumentsModel.message(for: error)
            }
        }
    }
}
