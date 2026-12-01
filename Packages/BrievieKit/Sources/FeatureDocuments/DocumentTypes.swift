import Foundation

/// The document and task types of the API with their Dutch names, in the order the pickers show them.
enum DocumentTypes {
    static let documentTypes: [(code: String, label: String)] = [
        ("invoice", DocumentStrings.docTypeInvoice),
        ("bill", DocumentStrings.docTypeBill),
        ("reminder", DocumentStrings.docTypeReminder),
        ("demand", DocumentStrings.docTypeDemand),
        ("assessment", DocumentStrings.docTypeAssessment),
        ("decision", DocumentStrings.docTypeDecision),
        ("policy", DocumentStrings.docTypePolicy),
        ("annual_statement", DocumentStrings.docTypeAnnualStatement),
        ("payslip", DocumentStrings.docTypePayslip),
        ("inspection", DocumentStrings.docTypeInspection),
        ("contract", DocumentStrings.docTypeContract),
        ("receipt", DocumentStrings.docTypeReceipt),
        ("information", DocumentStrings.docTypeInformation),
        ("other", DocumentStrings.docTypeOther)
    ]

    /// The types of an own document (`OwnDocumentType.all`), in the web's order.
    static let ownDocumentTypes: [(code: String, label: String)] = [
        ("identity", DocumentStrings.typeIdentity),
        ("diploma", DocumentStrings.typeDiploma),
        ("warranty", DocumentStrings.typeWarranty),
        ("tax_return", DocumentStrings.typeTaxReturn),
        ("medical", DocumentStrings.typeMedical),
        ("contract", DocumentStrings.docTypeContract),
        ("policy", DocumentStrings.docTypePolicy),
        ("payslip", DocumentStrings.docTypePayslip),
        ("annual_statement", DocumentStrings.docTypeAnnualStatement),
        ("receipt", DocumentStrings.docTypeReceipt),
        ("information", DocumentStrings.docTypeInformation),
        ("other", DocumentStrings.docTypeOther)
    ]

    static let taskTypes: [(code: String, label: String)] = [
        ("pay", DocumentStrings.taskTypePay),
        ("respond", DocumentStrings.taskTypeRespond),
        ("object", DocumentStrings.taskTypeObject),
        ("apply", DocumentStrings.taskTypeApply),
        ("inspection", DocumentStrings.taskTypeInspection),
        ("cancel", DocumentStrings.taskTypeCancel),
        ("renew", DocumentStrings.taskTypeRenew),
        ("file_tax", DocumentStrings.taskTypeFileTax),
        ("other", DocumentStrings.taskTypeOther)
    ]

    /// A code this app knows, or `other`: API v1 may add types later.
    static func knownDocumentType(_ code: String) -> String {
        documentTypes.contains { $0.code == code } ? code : "other"
    }

    static func knownTaskType(_ code: String) -> String {
        taskTypes.contains { $0.code == code } ? code : "other"
    }

    static func documentTypeLabel(_ code: String) -> String {
        (documentTypes + ownDocumentTypes).first { $0.code == code }?.label ?? DocumentStrings.docTypeOther
    }

    static func taskTypeLabel(_ code: String) -> String {
        // "expiry" is the reminder of an own document's end date: the server makes it, a review never picks it.
        if code == "expiry" { return DocumentStrings.taskTypeExpiry }
        return taskTypes.first { $0.code == code }?.label ?? DocumentStrings.taskTypeOther
    }
}

/// The Dutch name of a task type, for text outside this target (the title of a deadline in the calendar).
public enum TaskTypeName {
    public static func label(for code: String) -> String {
        DocumentTypes.taskTypeLabel(code)
    }
}
