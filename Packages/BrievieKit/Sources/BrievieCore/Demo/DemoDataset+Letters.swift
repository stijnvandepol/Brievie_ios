import Foundation

/// The ids and the made-up letters of the demo.
extension DemoDataset {
    static let workspaceID = id("5D4E0A10-0000-4000-8000-000000000001")
    static let meID = id("5D4E0A10-0000-4000-8000-0000000000A1")
    static let partnerID = id("5D4E0A10-0000-4000-8000-0000000000A2")
    static let healthLabelID = id("5D4E0A10-0000-4000-8000-0000000000B1")
    static let taxLabelID = id("5D4E0A10-0000-4000-8000-0000000000B2")
    static let homeLabelID = id("5D4E0A10-0000-4000-8000-0000000000B3")
    static let taxLetterID = id("5D4E0A10-0000-4000-8000-0000000000C1")
    static let energyLetterID = id("5D4E0A10-0000-4000-8000-0000000000C2")
    static let doctorLetterID = id("5D4E0A10-0000-4000-8000-0000000000C3")
    static let wasteLetterID = id("5D4E0A10-0000-4000-8000-0000000000C4")

    /// The provider name the demo's proposals carry: honest about where they come from.
    static let provider = "demo"

    static func id(_ text: String) -> UUID {
        UUID(uuidString: text) ?? UUID()
    }

    // MARK: - The letters

    /// Waiting for the user's check: the payment term is flagged ("Controleer dit goed"), a label is proposed.
    static func taxLetter(today: CalendarDate, now: Date) -> Letter {
        let written = today.adding(days: -4)
        let due = today.adding(days: 9)
        let text = """
            Fiscaal Servicecentrum
            Datum \(dutch(written))
            Aanslag inkomstenbelasting
            U moet € 312,40 betalen.
            Betaal dit bedrag vóór \(dutch(due)).
            Bent u het er niet mee eens? Maak dan bezwaar binnen zes weken.
            Dit is een voorbeeldbrief voor de demo van Brievie.
            """
        return Letter(
            id: taxLetterID, sender: "", documentType: "", letterDate: nil, createdAt: now.addingTimeInterval(-3_600),
            summaryText: "", summaryByAI: false, pageTexts: [text],
            proposals: [
                proposal("sender", "Fiscaal Servicecentrum", quote: "Fiscaal Servicecentrum", confidence: "0.97"),
                proposal("document_type", "assessment", confidence: "0.9"),
                proposal("letter_date", written.iso, quote: "Datum \(dutch(written))", confidence: "0.95"),
                proposal("summary", DemoStrings.taxSummary, confidence: "0.9"),
                proposal("invoice_amount_incl", "312.40", quote: "€ 312,40", confidence: "0.93"),
                proposal("action_type", "pay", group: 1, confidence: "0.9"),
                proposal("action_description", DemoStrings.taxTask, group: 1, confidence: "0.9"),
                proposal(
                    "action_deadline", due.iso, quote: "vóór \(dutch(due))", group: 1, confidence: "0.7",
                    needsAttention: true
                )
            ],
            suggestions: [
                Suggestion(
                    id: id("5D4E0A10-0000-4000-8000-0000000000D1"), action: .addAddressee, targetID: meID,
                    origin: .nameMatch, ruleName: "", quote: "U moet", confidence: Decimal(string: "0.9") ?? 0,
                    isPreselected: true
                ),
                Suggestion(
                    id: id("5D4E0A10-0000-4000-8000-0000000000D2"), action: .addLabel, targetID: taxLabelID,
                    origin: .ai, ruleName: "", quote: "inkomstenbelasting", confidence: Decimal(string: "0.8") ?? 0,
                    isPreselected: false
                )
            ],
            tasks: [], labelIDs: [], addresseeIDs: [], isReviewed: false, isUnread: false, trashedAt: nil
        )
    }

    static func energyLetter(today: CalendarDate, now: Date) -> Letter {
        let written = today.adding(days: -8)
        let due = today.adding(days: 20)
        let text = """
            Voorbeeld Energie
            Datum \(dutch(written))
            Jaarafrekening energie
            U heeft meer gebruikt dan u heeft betaald.
            U betaalt € 148,20 bij.
            Wij incasseren niet automatisch. Maak het bedrag over vóór \(dutch(due)).
            Dit is een voorbeeldbrief voor de demo van Brievie.
            """
        return Letter(
            id: energyLetterID, sender: "", documentType: "", letterDate: nil,
            createdAt: now.addingTimeInterval(-7_200), summaryText: "", summaryByAI: false, pageTexts: [text],
            proposals: [
                proposal("sender", "Voorbeeld Energie", quote: "Voorbeeld Energie", confidence: "0.97"),
                proposal("document_type", "annual_statement", confidence: "0.9"),
                proposal("letter_date", written.iso, quote: "Datum \(dutch(written))", confidence: "0.95"),
                proposal("summary", DemoStrings.energySummary, confidence: "0.9"),
                proposal("invoice_amount_incl", "148.20", quote: "€ 148,20", confidence: "0.93"),
                proposal("action_type", "pay", group: 1, confidence: "0.9"),
                proposal("action_description", DemoStrings.energyTask, group: 1, confidence: "0.9"),
                proposal("action_deadline", due.iso, quote: "vóór \(dutch(due))", group: 1, confidence: "0.95")
            ],
            suggestions: [],
            tasks: [], labelIDs: [], addresseeIDs: [], isReviewed: false, isUnread: false, trashedAt: nil
        )
    }

    /// Already confirmed, with one open task: the one to "afhandelen".
    static func doctorLetter(today: CalendarDate, now: Date) -> Letter {
        let written = today.adding(days: -2)
        let due = today.adding(days: 3)
        let text = """
            Huisartsenpraktijk De Linde
            Datum \(dutch(written))
            Controleafspraak
            Het is tijd voor uw jaarlijkse controle.
            Wilt u vóór \(dutch(due)) bellen voor een afspraak?
            Wij zijn bereikbaar op werkdagen van 8.00 tot 10.00 uur.
            Dit is een voorbeeldbrief voor de demo van Brievie.
            """
        let task = ConfirmedTask(
            id: id("5D4E0A10-0000-4000-8000-0000000000E1"), type: "respond", description: DemoStrings.doctorTask,
            deadline: due, deadlineSource: "in_document", deadlineQuote: "vóór \(dutch(due))",
            assignedToID: meID, assignedToName: DemoStrings.personMe
        )
        return Letter(
            id: doctorLetterID, sender: "Huisartsenpraktijk De Linde", documentType: "information",
            letterDate: written, createdAt: now.addingTimeInterval(-86_400), summaryText: DemoStrings.doctorSummary,
            summaryByAI: true, pageTexts: [text], proposals: [], suggestions: [], tasks: [task],
            labelIDs: [healthLabelID], addresseeIDs: [meID], isReviewed: true, isUnread: true, trashedAt: nil
        )
    }

    /// Confirmed, nothing to do: shows a letter that is handled.
    static func wasteLetter(today: CalendarDate, now: Date) -> Letter {
        let written = today.adding(days: -20)
        let text = """
            Gemeente Voorbeeldstad
            Datum \(dutch(written))
            Afvalkalender voor volgend jaar
            In de bijlage vindt u de ophaaldagen van uw afval.
            U hoeft niets te doen.
            Dit is een voorbeeldbrief voor de demo van Brievie.
            """
        return Letter(
            id: wasteLetterID, sender: "Gemeente Voorbeeldstad", documentType: "information", letterDate: written,
            createdAt: now.addingTimeInterval(-86_400 * 20), summaryText: DemoStrings.wasteSummary, summaryByAI: true,
            pageTexts: [text], proposals: [], suggestions: [], tasks: [], labelIDs: [homeLabelID],
            addresseeIDs: [meID, partnerID], isReviewed: true, isUnread: false, trashedAt: nil
        )
    }

    static func proposal(
        _ field: String, _ value: String, quote: String = "", group: Int = 0, confidence: String,
        needsAttention: Bool = false
    ) -> Proposal {
        Proposal(
            field: field, group: group, value: value, quote: quote, confidence: Decimal(string: confidence) ?? 0,
            needsAttention: needsAttention, provider: provider, model: provider
        )
    }

    /// "1 december 2026", always in Dutch: it is quoted from a Dutch letter, so it must match the letter's text.
    static func dutch(_ date: CalendarDate) -> String {
        let months = [
            "januari", "februari", "maart", "april", "mei", "juni", "juli", "augustus", "september", "oktober",
            "november", "december"
        ]
        return "\(date.day) \(months[(date.month - 1) % 12]) \(date.year)"
    }
}
