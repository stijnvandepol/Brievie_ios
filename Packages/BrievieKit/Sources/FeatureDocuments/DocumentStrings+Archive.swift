import Foundation

extension DocumentStrings {
    /// Menu entry and title of the archive: every checked letter and every own document.
    static let archiveTitle = String(
        localized: "archive.title",
        defaultValue: "Archief",
        bundle: .module
    )
    /// Under the archive title. %lld is the number shown.
    static let archiveCount = String(
        localized: "archive.count",
        defaultValue: "%lld documenten",
        bundle: .module
    )
    static let archiveCountOne = String(localized: "archive.count.one", defaultValue: "1 document", bundle: .module)
    static let taskTypeExpiry = String(localized: "task.expiry", defaultValue: "Verloopt", bundle: .module)
    /// Empty archive.
    static let archiveEmpty = String(
        localized: "archive.empty",
        defaultValue: """
        Nog niets in je archief. Brieven komen hier zodra je ze hebt gecontroleerd. Voeg een document toe \
        met 'Document toevoegen'.
        """,
        bundle: .module
    )
    /// Empty archive with filters on.
    static let archiveEmptyFiltered = String(
        localized: "archive.empty.filtered",
        defaultValue: "Geen documenten met deze filters.",
        bundle: .module
    )
    /// The + on the archive.
    static let archiveAdd = String(
        localized: "archive.add",
        defaultValue: "Document toevoegen",
        bundle: .module
    )
    /// Button and title of the archive's filter sheet.
    static let archiveFilters = String(
        localized: "archive.filters",
        defaultValue: "Filters",
        bundle: .module
    )
    /// Removes every archive filter.
    static let archiveFiltersClear = String(
        localized: "archive.filters.clear",
        defaultValue: "Wis filters",
        bundle: .module
    )
    /// Closes the filter sheet.
    static let archiveFiltersDone = String(
        localized: "archive.filters.done",
        defaultValue: "Klaar",
        bundle: .module
    )
    /// Filter: letter or own document.
    static let archiveFilterKind = String(
        localized: "archive.filter.kind",
        defaultValue: "Soort",
        bundle: .module
    )
    /// Filter: the document type.
    static let archiveFilterType = String(
        localized: "archive.filter.type",
        defaultValue: "Type",
        bundle: .module
    )
    /// Filter: the person.
    static let archiveFilterPerson = String(
        localized: "archive.filter.person",
        defaultValue: "Van wie",
        bundle: .module
    )
    /// Filter: the sender.
    static let archiveFilterSender = String(
        localized: "archive.filter.sender",
        defaultValue: "Afzender",
        bundle: .module
    )
    /// Filter: the year of the date.
    static let archiveFilterYear = String(
        localized: "archive.filter.year",
        defaultValue: "Jaar",
        bundle: .module
    )
    /// Filter: one label.
    static let archiveFilterLabel = String(
        localized: "archive.filter.label",
        defaultValue: "Label",
        bundle: .module
    )
    /// Filter: documents whose end date is near or past.
    static let archiveFilterExpiring = String(
        localized: "archive.filter.expiring",
        defaultValue: "Loopt af",
        bundle: .module
    )
    /// No filter for this field.
    static let archiveFilterAny = String(
        localized: "archive.filter.any",
        defaultValue: "Alles",
        bundle: .module
    )
    /// Kind letter.
    static let archiveKindLetter = String(
        localized: "archive.kind.letter",
        defaultValue: "Brief",
        bundle: .module
    )
    /// Kind own document.
    static let archiveKindDocument = String(
        localized: "archive.kind.document",
        defaultValue: "Eigen document",
        bundle: .module
    )
    /// Badge with the end date. %@ is a date.
    static let archiveValidUntil = String(
        localized: "archive.validUntil",
        defaultValue: "Geldig tot %@",
        bundle: .module
    )
    /// Badge when the end date has passed.
    static let archiveExpired = String(
        localized: "archive.expired",
        defaultValue: "Verlopen",
        bundle: .module
    )
    /// Keep date. %@ is a date.
    static let archiveKeepUntil = String(
        localized: "archive.keepUntil",
        defaultValue: "Bewaren tot %@",
        bundle: .module
    )
    /// Older server without listArchive.
    static let archiveNotSupported = String(
        localized: "archive.notSupported",
        defaultValue: "Je server kent het archief nog niet. Werk Brievie op je server bij.",
        bundle: .module
    )
    /// A filter value with its count.
    static let archiveFacetCount = String(
        localized: "archive.facetCount",
        defaultValue: "%1$@ (%2$lld)",
        bundle: .module
    )
    /// Own document type.
    static let typeIdentity = String(
        localized: "type.identity",
        defaultValue: "Identiteitsbewijs",
        bundle: .module
    )
    /// Own document type.
    static let typeDiploma = String(
        localized: "type.diploma",
        defaultValue: "Diploma",
        bundle: .module
    )
    /// Own document type.
    static let typeWarranty = String(
        localized: "type.warranty",
        defaultValue: "Garantiebewijs",
        bundle: .module
    )
    /// Own document type.
    static let typeTaxReturn = String(
        localized: "type.taxReturn",
        defaultValue: "Belastingaangifte",
        bundle: .module
    )
    /// Own document type.
    static let typeMedical = String(
        localized: "type.medical",
        defaultValue: "Medisch",
        bundle: .module
    )
    /// Title of the form after scanning an own document.
    static let keepTitle = String(
        localized: "keep.title",
        defaultValue: "Dit document bewaren",
        bundle: .module
    )
    /// Saves the own document.
    static let keepSave = String(
        localized: "keep.save",
        defaultValue: "Bewaren",
        bundle: .module
    )
    /// Closes the form.
    static let keepCancel = String(
        localized: "keep.cancel",
        defaultValue: "Annuleren",
        bundle: .module
    )
    /// The own document's name.
    static let keepFieldTitle = String(
        localized: "keep.field.title",
        defaultValue: "Titel",
        bundle: .module
    )
    /// The own document's type.
    static let keepFieldType = String(
        localized: "keep.field.type",
        defaultValue: "Soort document",
        bundle: .module
    )
    /// The own document's date.
    static let keepFieldDate = String(
        localized: "keep.field.date",
        defaultValue: "Datum",
        bundle: .module
    )
    /// Section with the persons.
    static let keepFieldPersons = String(
        localized: "keep.field.persons",
        defaultValue: "Van wie",
        bundle: .module
    )
    /// Section with the labels.
    static let keepFieldLabels = String(
        localized: "keep.field.labels",
        defaultValue: "Labels",
        bundle: .module
    )
    /// Toggle and date: the end date.
    static let keepFieldExpires = String(
        localized: "keep.field.expires",
        defaultValue: "Geldig tot",
        bundle: .module
    )
    /// Picker: days before the end date.
    static let keepFieldRemind = String(
        localized: "keep.field.remind",
        defaultValue: "Herinner me",
        bundle: .module
    )
    /// A reminder lead time.
    static let keepRemindDays = String(
        localized: "keep.remindDays",
        defaultValue: "%lld dagen vooraf",
        bundle: .module
    )
    /// Toggle and date: deleting for good is refused before it.
    static let keepFieldRetain = String(
        localized: "keep.field.retain",
        defaultValue: "Bewaren tot",
        bundle: .module
    )
    /// Switch: the document is private.
    static let keepFieldPrivate = String(
        localized: "keep.field.private",
        defaultValue: "Alleen voor deze persoon",
        bundle: .module
    )
    /// Under the private switch when it is on.
    static let keepPrivateNote = String(
        localized: "keep.private.note",
        defaultValue: "Alleen de mensen bij Van wie, wie voor hen beheert en jij kunnen dit zien.",
        bundle: .module
    )
    /// The title is empty.
    static let keepTitleMissing = String(
        localized: "keep.titleMissing",
        defaultValue: "Geef het document een titel.",
        bundle: .module
    )
    /// Default title of a new own document. %@ is today's date.
    static let keepDefaultTitle = String(
        localized: "keep.defaultTitle",
        defaultValue: "Scan %@",
        bundle: .module
    )
    /// Own document detail: the title.
    static let detailTitle = String(
        localized: "detail.title",
        defaultValue: "Titel",
        bundle: .module
    )
    /// Opens the edit form of an own document.
    static let detailEdit = String(
        localized: "detail.edit",
        defaultValue: "Wijzigen",
        bundle: .module
    )
    /// updateDocumentDetails failed.
    static let detailSaveFailed = String(
        localized: "detail.saveFailed",
        defaultValue: "Opslaan lukte niet. Probeer het opnieuw.",
        bundle: .module
    )

    /// The strings of this part by catalog key, for the parity test (merged into `all`).
    static let archiveStrings: [String: String] = [
        "archive.title": archiveTitle,
        "archive.count": archiveCount,
        "archive.count.one": archiveCountOne,
        "task.expiry": taskTypeExpiry,
        "archive.empty": archiveEmpty,
        "archive.empty.filtered": archiveEmptyFiltered,
        "archive.add": archiveAdd,
        "archive.filters": archiveFilters,
        "archive.filters.clear": archiveFiltersClear,
        "archive.filters.done": archiveFiltersDone,
        "archive.filter.kind": archiveFilterKind,
        "archive.filter.type": archiveFilterType,
        "archive.filter.person": archiveFilterPerson,
        "archive.filter.sender": archiveFilterSender,
        "archive.filter.year": archiveFilterYear,
        "archive.filter.label": archiveFilterLabel,
        "archive.filter.expiring": archiveFilterExpiring,
        "archive.filter.any": archiveFilterAny,
        "archive.kind.letter": archiveKindLetter,
        "archive.kind.document": archiveKindDocument,
        "archive.validUntil": archiveValidUntil,
        "archive.expired": archiveExpired,
        "archive.keepUntil": archiveKeepUntil,
        "archive.notSupported": archiveNotSupported,
        "archive.facetCount": archiveFacetCount,
        "type.identity": typeIdentity,
        "type.diploma": typeDiploma,
        "type.warranty": typeWarranty,
        "type.taxReturn": typeTaxReturn,
        "type.medical": typeMedical,
        "keep.title": keepTitle,
        "keep.save": keepSave,
        "keep.cancel": keepCancel,
        "keep.field.title": keepFieldTitle,
        "keep.field.type": keepFieldType,
        "keep.field.date": keepFieldDate,
        "keep.field.persons": keepFieldPersons,
        "keep.field.labels": keepFieldLabels,
        "keep.field.expires": keepFieldExpires,
        "keep.field.remind": keepFieldRemind,
        "keep.remindDays": keepRemindDays,
        "keep.field.retain": keepFieldRetain,
        "keep.field.private": keepFieldPrivate,
        "keep.private.note": keepPrivateNote,
        "keep.titleMissing": keepTitleMissing,
        "keep.defaultTitle": keepDefaultTitle,
        "detail.title": detailTitle,
        "detail.edit": detailEdit,
        "detail.saveFailed": detailSaveFailed
    ]
}
