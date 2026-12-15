import BrievieCore
import Foundation

/// "Wie kan dit zien?" (host PR #40): the private mark with its readers, "Privé maken" and "Niet meer privé",
/// with the web's rules: a member makes any letter private; only someone it is addressed to (or anyone while
/// nobody addressed reads it, as the server says in `canMakePublic`) makes it visible again. Shares stay.
extension ConfirmedDocumentModel {
    public enum PrivacyQuestion: Equatable, Sendable {
        case makePrivate
        case makePublic
    }

    /// The letter is private.
    public var isPrivate: Bool { detail.summary.archive.isPrivate }

    /// "Privé voor Anne en Bob", "Privé" when the server names nobody; `nil` for a letter that is not private.
    public var privacyLine: String? {
        isPrivate ? Self.privateSentence(detail.summary.archive.readerNames) : nil
    }

    /// The server says who may see the letter (one before "Wie ziet wat" does not: the section stays away).
    public var showsPrivacy: Bool { detail.summary.archive.knowsVisibility }

    public var canMakePrivate: Bool { canEdit && showsPrivacy && !isPrivate }

    public var canMakePublic: Bool { canEdit && isPrivate && detail.canMakePublic }

    public func askPrivacy(_ question: PrivacyQuestion) {
        guard question == .makePrivate ? canMakePrivate : canMakePublic else { return }
        privacyError = nil
        privacyQuestion = question
    }

    /// Sends the question's answer; the shares the letter has stay. The letter loads again so every mark is the
    /// server's. The dialog closes (and clears `privacyQuestion`) the moment a button is tapped, before this runs:
    /// the screen therefore hands over the question it was showing.
    public func answerPrivacy(_ asked: PrivacyQuestion? = nil) async {
        guard let question = asked ?? privacyQuestion else { return }
        privacyQuestion = nil
        let id = detail.summary.id
        do {
            let answer = try await documents.setVisibility(
                id, isPrivate: question == .makePrivate, sharedUserIDs: detail.sharedUserIDs
            )
            guard answer.canRead else {
                privacyError = DocumentStrings.privacyGone
                return
            }
            if let fresh = try? await documents.detail(id) { show(fresh) }
        } catch {
            privacyError = switch error {
            case .cannotMakePublic: DocumentStrings.privacyErrorCannotMakePublic
            default: DocumentsModel.message(for: error)
            }
        }
    }

    /// "Anne", "Anne en Bob", "Anne, Bob en Carla" inside "Privé voor ...".
    static func privateSentence(_ names: [String]) -> String {
        guard let last = names.last else { return DocumentStrings.privacyPrivate }
        let list = names.count == 1
            ? last
            : String(format: DocumentStrings.privacyNamesAnd, names.dropLast().joined(separator: ", "), last)
        return String(format: DocumentStrings.privacyPrivateFor, list)
    }
}
