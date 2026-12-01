import Foundation

extension DocumentStrings {
    /// Badge of a private letter in a list, and the title of its section.
    static let privacyPrivate = String(
        localized: "privacy.private",
        defaultValue: "Privé",
        bundle: .module
    )
    /// Who may read a private letter. %@ is a list of names.
    static let privacyPrivateFor = String(
        localized: "privacy.privateFor",
        defaultValue: "Privé voor %@",
        bundle: .module
    )
    /// Joins the last name to the others: 'Anne, Bob en Carla'.
    static let privacyNamesAnd = String(
        localized: "privacy.names.and",
        defaultValue: "%1$@ en %2$@",
        bundle: .module
    )
    /// Header of the section about who may read the letter.
    static let privacyHeader = String(
        localized: "privacy.header",
        defaultValue: "Wie kan dit zien?",
        bundle: .module
    )
    /// A letter that is not private.
    static let privacyEveryone = String(
        localized: "privacy.everyone",
        defaultValue: "Wie deze brief mag zien, volgt de instellingen van Wie ziet wat.",
        bundle: .module
    )
    /// Button and question on a letter.
    static let privacyMakePrivate = String(
        localized: "privacy.makePrivate",
        defaultValue: "Privé maken",
        bundle: .module
    )
    /// Under the question Make private.
    static let privacyMakePrivateMessage = String(
        localized: "privacy.makePrivate.message",
        defaultValue: """
        Alleen jij, wie de brief scande, de mensen op wier naam hij staat en met wie hij gedeeld is, kunnen \
        hem dan lezen.
        """,
        bundle: .module
    )
    /// Button on a private letter.
    static let privacyMakePublic = String(
        localized: "privacy.makePublic",
        defaultValue: "Niet meer privé",
        bundle: .module
    )
    /// Question before a private letter becomes visible again.
    static let privacyMakePublicTitle = String(
        localized: "privacy.makePublic.title",
        defaultValue: "Niet meer privé maken?",
        bundle: .module
    )
    /// Under the question No longer private.
    static let privacyMakePublicMessage = String(
        localized: "privacy.makePublic.message",
        defaultValue: """
        Wie deze brief mag zien, volgt daarna weer de instellingen van Wie ziet wat. Met wie je hem deelde, \
        houdt hem.
        """,
        bundle: .module
    )
    /// Closes the privacy question.
    static let privacyCancel = String(
        localized: "privacy.cancel",
        defaultValue: "Annuleren",
        bundle: .module
    )
    /// 403 cannot_make_public.
    static let privacyErrorCannotMakePublic = String(
        localized: "privacy.error.cannotMakePublic",
        defaultValue: "Dat kan alleen iemand op wier naam de brief staat.",
        bundle: .module
    )
    /// The member no longer reads the letter after the change.
    static let privacyGone = String(
        localized: "privacy.gone",
        defaultValue: "Je kunt deze brief nu niet meer openen.",
        bundle: .module
    )

    /// The strings of this part by catalog key, for the parity test (merged into `all`).
    static let privacy: [String: String] = [
        "privacy.private": privacyPrivate,
        "privacy.privateFor": privacyPrivateFor,
        "privacy.names.and": privacyNamesAnd,
        "privacy.header": privacyHeader,
        "privacy.everyone": privacyEveryone,
        "privacy.makePrivate": privacyMakePrivate,
        "privacy.makePrivate.message": privacyMakePrivateMessage,
        "privacy.makePublic": privacyMakePublic,
        "privacy.makePublic.title": privacyMakePublicTitle,
        "privacy.makePublic.message": privacyMakePublicMessage,
        "privacy.cancel": privacyCancel,
        "privacy.error.cannotMakePublic": privacyErrorCannotMakePublic,
        "privacy.gone": privacyGone
    ]
}
