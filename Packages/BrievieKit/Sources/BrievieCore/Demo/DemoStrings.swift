import Foundation

/// The words of the demo data that depend on the language of the app: the explanation, the tasks, the labels and the
/// people's roles. The letters themselves stay Dutch: they are Dutch post. The String Catalog is the source of truth
/// in the app; `defaultValue` repeats the Dutch text so that `swift test`, which does not compile catalogs, sees the
/// same words. `DemoStringsTests` keeps the two equal.
enum DemoStrings {
    static var workspaceName: String {
        String(localized: "demo.workspace.name", defaultValue: "Voorbeeldhuishouden", bundle: .module)
    }

    /// The person the demo is "about": the signed-in member, named by role, never by a made-up name.
    static var personMe: String {
        String(localized: "demo.person.me", defaultValue: "Jij", bundle: .module)
    }

    static var personPartner: String {
        String(localized: "demo.person.partner", defaultValue: "Partner", bundle: .module)
    }

    static var labelHealth: String {
        String(localized: "demo.label.health", defaultValue: "Zorg", bundle: .module)
    }

    static var labelTax: String {
        String(localized: "demo.label.tax", defaultValue: "Belasting", bundle: .module)
    }

    static var labelHome: String {
        String(localized: "demo.label.home", defaultValue: "Wonen", bundle: .module)
    }

    static var taxSummary: String {
        String(
            localized: "demo.tax.summary",
            defaultValue: """
                Dit is een aanslag inkomstenbelasting. Je moet € 312,40 betalen. \
                Je kunt binnen zes weken bezwaar maken als je het er niet mee eens bent.
                """,
            bundle: .module
        )
    }

    static var taxTask: String {
        String(localized: "demo.tax.task", defaultValue: "Betaal de aanslag inkomstenbelasting", bundle: .module)
    }

    static var doctorSummary: String {
        String(
            localized: "demo.doctor.summary",
            defaultValue: """
                De huisarts vraagt je om een controleafspraak te maken. \
                Bel de praktijk op een werkdag tussen 8 en 10 uur.
                """,
            bundle: .module
        )
    }

    static var doctorTask: String {
        String(
            localized: "demo.doctor.task", defaultValue: "Bel de huisarts voor een controleafspraak", bundle: .module
        )
    }

    static var energySummary: String {
        String(
            localized: "demo.energy.summary",
            defaultValue: """
                Dit is de jaarafrekening van je energie. Je hebt meer gebruikt dan je betaald hebt, \
                dus je moet € 148,20 bijbetalen.
                """,
            bundle: .module
        )
    }

    static var energyTask: String {
        String(
            localized: "demo.energy.task", defaultValue: "Betaal de bijbetaling van de jaarafrekening",
            bundle: .module
        )
    }

    static var wasteSummary: String {
        String(
            localized: "demo.waste.summary",
            defaultValue: "De gemeente stuurt de afvalkalender voor volgend jaar. Je hoeft niets te doen.",
            bundle: .module
        )
    }

    /// Every key and its resolved text, for the catalog test.
    static var all: [(key: String, value: String)] {
        [
            ("demo.workspace.name", workspaceName), ("demo.person.me", personMe),
            ("demo.person.partner", personPartner), ("demo.label.health", labelHealth),
            ("demo.label.tax", labelTax), ("demo.label.home", labelHome), ("demo.tax.summary", taxSummary),
            ("demo.tax.task", taxTask), ("demo.doctor.summary", doctorSummary), ("demo.doctor.task", doctorTask),
            ("demo.energy.summary", energySummary), ("demo.energy.task", energyTask),
            ("demo.waste.summary", wasteSummary)
        ]
    }
}
