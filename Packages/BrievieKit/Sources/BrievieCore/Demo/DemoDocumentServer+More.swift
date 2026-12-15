import Foundation

/// Search, the trash and the archive of the demo.
extension DemoDocumentServer {
    // MARK: - Search

    public func search(_ query: DocumentSearchQuery, in scope: DocumentScope) async throws -> DocumentSearchPage {
        read { data in
            let needle = query.text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard !needle.isEmpty else { return DocumentSearchPage(hits: []) }
            let hits = data.live.compactMap { letter -> DocumentSearchHit? in
                let proposed = letter.proposals.first { $0.field == "sender" }?.value ?? ""
                let sender = letter.isReviewed ? letter.sender : proposed
                let text = ([sender, letter.summaryText] + letter.pageTexts).joined(separator: "\n")
                guard let range = text.range(of: needle, options: .caseInsensitive) else { return nil }
                return DocumentSearchHit(
                    document: data.summary(of: letter), snippet: Self.snippet(of: text, around: range)
                )
            }
            return DocumentSearchPage(hits: hits)
        }
    }

    /// The hit with some words around it: the cut ends fall on a word boundary (never "ecember 2026"), and a cut is
    /// marked with "…". Line breaks become spaces.
    static func snippet(
        of text: String, around hit: Range<String.Index>, before: Int = 30, after: Int = 40
    ) -> [SnippetPart] {
        let head = Array(String(text[..<hit.lowerBound]).replacingOccurrences(of: "\n", with: " "))
        let tail = Array(String(text[hit.upperBound...]).replacingOccurrences(of: "\n", with: " "))
        var lead = String(head.suffix(before))
        if head.count > before {
            // The first word is cut unless the cut fell right at a space: leave that part out.
            let atSpace = head[head.count - before - 1] == " " || head[head.count - before] == " "
            if !atSpace, let space = lead.firstIndex(of: " ") { lead = String(lead[space...]) }
            lead = "…" + String(lead.drop { $0 == " " })
        }
        var trail = String(tail.prefix(after))
        if tail.count > after {
            let atSpace = tail[after] == " " || tail[after - 1] == " "
            if !atSpace, let space = trail.lastIndex(of: " ") { trail = String(trail[..<space]) }
            while trail.last == " " { trail.removeLast() }
            trail += "…"
        }
        return [
            SnippetPart(text: lead, isHit: false), SnippetPart(text: String(text[hit]), isHit: true),
            SnippetPart(text: trail, isHit: false)
        ]
    }

    // MARK: - Trash

    public func trash(_ id: UUID, in scope: DocumentScope) async throws -> TrashedDocument {
        try change { data in
            guard let slot = data.index(of: id) else { throw Self.notFound }
            let now = Date()
            data.letters[slot].trashedAt = now
            return Self.trashed(data.letters[slot], data: data)
        }
    }

    public func restore(_ id: UUID, in scope: DocumentScope) async throws -> DocumentDetail {
        try change { data in
            guard let slot = data.index(of: id) else { throw Self.notFound }
            data.letters[slot].trashedAt = nil
            return data.detail(of: data.letters[slot])
        }
    }

    public func trashList(in scope: DocumentScope) async throws -> TrashList {
        read { data in
            let items = data.letters.filter { $0.trashedAt != nil }.map { Self.trashed($0, data: data) }
            return TrashList(items: items, retentionDays: 30, total: items.count)
        }
    }

    private static func trashed(_ letter: DemoDataset.Letter, data: DemoDataset) -> TrashedDocument {
        let slot = letter.trashedAt ?? Date()
        return TrashedDocument(
            summary: data.summary(of: letter), trashedAt: slot, trashedByName: DemoStrings.personMe,
            purgeAfter: slot.addingTimeInterval(30 * 86_400)
        )
    }

    // MARK: - Archive

    public func archive(filter: ArchiveFilter, in scope: DocumentScope) async throws -> [DocumentSummary] {
        read { data in
            data.live.filter { letter in
                guard letter.isReviewed else { return false }
                if let kind = filter.kind, kind != .letter { return false }
                if !filter.documentType.isEmpty, letter.documentType != filter.documentType { return false }
                if let person = filter.personID, !letter.addresseeIDs.contains(person) { return false }
                if !filter.sender.isEmpty, letter.sender != filter.sender { return false }
                if let year = filter.year, letter.letterDate?.year != year { return false }
                if let label = filter.labelID, !letter.labelIDs.contains(label) { return false }
                return !filter.expiring
            }.sorted { $0.createdAt > $1.createdAt }.map { data.summary(of: $0) }
        }
    }

    public func archiveFacets(in scope: DocumentScope) async throws -> ArchiveFacets {
        read { data in
            let reviewed = data.live.filter(\.isReviewed)
            func counted(_ values: [String]) -> [ArchiveFacet] {
                Dictionary(grouping: values, by: { $0 }).map { ArchiveFacet(value: $0.key, count: $0.value.count) }
                    .sorted { $0.value < $1.value }
            }
            return ArchiveFacets(
                kinds: [ArchiveFacet(value: DocumentKind.letter.rawValue, count: reviewed.count)],
                types: counted(reviewed.map(\.documentType)), senders: counted(reviewed.map(\.sender)),
                years: counted(reviewed.compactMap { $0.letterDate.map { String($0.year) } })
            )
        }
    }

    public func updateDetails(
        _ id: UUID, change: DocumentDetailsChange, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        try await document(id, in: scope)
    }

    public func setVisibility(
        _ id: UUID, isPrivate: Bool, sharedUserIDs: [UUID], in scope: DocumentScope
    ) async throws -> DocumentVisibility {
        try change { data in
            guard data.setPrivate(id, isPrivate) else { throw Self.notFound }
            return DocumentVisibility(
                isPrivate: isPrivate, readerNames: [], sharedUserIDs: sharedUserIDs, canRead: true
            )
        }
    }
}
