import BrievieCore
import Foundation

// "Verwijderen": the letter goes to the trash, after a question.
extension ReviewModel {
    /// A member or admin, on a server with a trash, for a letter to check or a confirmed one; not while saving.
    public var canTrash: Bool {
        canEdit && trashAvailable && (state == .review || state == .done) && !isSaving
    }

    /// The question before "Naar de prullenbak", as the web asks it: a keep date first ("Bewaren tot 1 jan 2031.
    /// Weet je het zeker?"), else "Document verwijderen?" or "Brief verwijderen?".
    public var trashQuestion: String {
        let summary = detail?.summary
        if let keep = summary?.archive.retainUntil {
            return String(format: DocumentStrings.trashRetainedFormat, keep.display)
        }
        return summary?.isOwnDocument == true ? DocumentStrings.trashDocumentQuestion : DocumentStrings.trashQuestion
    }

    /// "Verwijderen" asks first; nothing is sent yet.
    public func askToTrash() {
        guard canTrash else { return }
        asksToTrash = true
    }

    /// "Naar de prullenbak": one request, also when tapped twice. On success the screen closes and the post list
    /// offers the undo.
    public func trash() async {
        asksToTrash = false
        guard canTrash else { return }
        isSaving = true
        saveError = nil
        defer { isSaving = false }
        do {
            _ = try await documents.trash(documentID)
            state = .trashed
            onTrashed?(documentID)
        } catch {
            handle(error) { saveError = DocumentsModel.message(for: $0) }
        }
    }
}
