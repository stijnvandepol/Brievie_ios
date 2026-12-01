import BrievieCore
import Foundation

/// "Dit document bewaren": the form after scanning an own document. Pure: the view binds to it, the scan flow
/// sends `upload`. A sensitive type switches "Alleen voor deze persoon" on, until the member sets the switch
/// themselves.
public struct OwnDocumentForm: Equatable, Sendable {
    public var title: String
    public private(set) var documentType = "other"
    public var documentDate: CalendarDate
    public var personIDs: Set<UUID> = []
    public var labelIDs: Set<UUID> = []
    public var hasExpiry = false
    public var expiresOn: CalendarDate
    public var remindDays = 30
    public var hasRetention = false
    public var retainUntil: CalendarDate
    public private(set) var isPrivate = false
    /// The member set the switch: a later type no longer changes it.
    private var privateIsChosen = false

    /// - Parameters:
    ///   - today: the day of the scan, for the title ("Scan 1 dec 2026") and the date.
    ///   - ownPersonID: the member's own person, preselected under "Van wie".
    public init(today: CalendarDate, ownPersonID: UUID? = nil) {
        let style = Date.FormatStyle(date: .abbreviated, time: .omitted, locale: .autoupdatingCurrent)
        let shown = today.date(in: .current).formatted(style)
        title = String(format: DocumentStrings.keepDefaultTitle, shown)
        documentDate = today
        expiresOn = today
        retainUntil = today
        if let ownPersonID { personIDs = [ownPersonID] }
    }

    public mutating func setType(_ code: String) {
        documentType = OwnDocumentType.all.contains(code) ? code : "other"
        if !privateIsChosen { isPrivate = OwnDocumentType.sensitive.contains(documentType) }
    }

    public mutating func setPrivate(_ value: Bool) {
        isPrivate = value
        privateIsChosen = true
    }

    public var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var canSave: Bool { !trimmedTitle.isEmpty }

    public var upload: OwnDocumentUpload {
        OwnDocumentUpload(
            title: trimmedTitle, documentType: documentType, documentDate: documentDate,
            personIDs: personIDs.sorted { $0.uuidString < $1.uuidString },
            labelIDs: labelIDs.sorted { $0.uuidString < $1.uuidString },
            expiresOn: hasExpiry ? expiresOn : nil, remindDays: remindDays,
            retainUntil: hasRetention ? retainUntil : nil, isPrivate: isPrivate
        )
    }
}
