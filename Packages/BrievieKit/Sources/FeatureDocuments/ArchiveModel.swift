import BrievieCore
import Foundation
import Observation

/// "Archief" (host archive plan, under Meer): every checked letter and every own document the member may see,
/// newest first, with the web's filters (Soort, Type, Van wie, Afzender, Jaar, Label, Loopt af). The server
/// counts the filter values; nothing is counted here.
@MainActor
@Observable
public final class ArchiveModel {
    public enum State: Equatable, Sendable {
        case loading
        case loaded
        case failed(message: String)
    }

    /// One document in the archive's words.
    public struct Item: Identifiable, Equatable, Sendable {
        public let row: DocumentsModel.Row
        public let isOwnDocument: Bool
        /// "Geldig tot 12 mrt 2031" or "Verlopen"; `nil` without an end date.
        public let expiry: String?
        public let isExpired: Bool

        public var id: UUID { row.id }

        public var accessibilityLabel: String {
            var parts = [row.accessibilityLabel]
            parts.insert(isOwnDocument ? DocumentStrings.archiveKindDocument : DocumentStrings.archiveKindLetter, at: 0)
            if let expiry { parts.append(expiry) }
            return parts.joined(separator: ", ")
        }
    }

    public private(set) var state: State = .loading
    public private(set) var items: [Item] = []
    public private(set) var facets = ArchiveFacets()
    public private(set) var persons: [Person] = []
    public private(set) var labels: [DocumentLabel] = []
    public private(set) var filter = ArchiveFilter()
    /// The filter sheet is open.
    public var showsFilters = false

    let documents: WorkspaceDocuments
    private let today: () -> CalendarDate
    private let onRevoked: @MainActor () -> Void
    private let onMissingPairing: @MainActor () -> Void
    /// Counts loads: an answer for an older filter is dropped.
    @ObservationIgnored private var generation = 0

    public init(
        documents: WorkspaceDocuments, today: @escaping () -> CalendarDate = { CalendarDate(Date(), in: .current) },
        onRevoked: @escaping @MainActor () -> Void, onMissingPairing: @escaping @MainActor () -> Void
    ) {
        self.documents = documents
        self.today = today
        self.onRevoked = onRevoked
        self.onMissingPairing = onMissingPairing
    }

    /// "12 documenten".
    public var countLine: String {
        items.count == 1 ? DocumentStrings.archiveCountOne : String(format: DocumentStrings.archiveCount, items.count)
    }

    public var emptyText: String {
        filter.isEmpty ? DocumentStrings.archiveEmpty : DocumentStrings.archiveEmptyFiltered
    }

    public func load() async {
        generation += 1
        let started = generation
        let filter = filter
        let documents = documents
        async let list = Self.list(documents, filter: filter)
        async let facets = try? documents.archiveFacets()
        async let persons = try? documents.persons()
        async let labels = try? documents.labels()
        let (listAnswer, facetAnswer, personAnswer, labelAnswer) = await (list, facets, persons, labels)
        guard started == generation else { return }
        switch listAnswer {
        case let .success(answer):
            if let facetAnswer { self.facets = facetAnswer }
            if let personAnswer { self.persons = personAnswer }
            if let labelAnswer { self.labels = labelAnswer }
            items = answer.map(item(for:))
            state = .loaded
        case let .failure(error):
            fail(error)
        }
    }

    private func fail(_ error: DocumentsError) {
        switch error {
        case .revoked: onRevoked()
        case .missingPairing: onMissingPairing()
        case .cancelled: return
        case .notSupported: state = .failed(message: DocumentStrings.archiveNotSupported)
        default: state = .failed(message: DocumentsModel.message(for: error))
        }
    }

    private nonisolated static func list(
        _ documents: WorkspaceDocuments, filter: ArchiveFilter
    ) async -> Result<[DocumentSummary], DocumentsError> {
        do {
            return .success(try await documents.archive(filter: filter))
        } catch {
            return .failure(error)
        }
    }

    /// Applies new filters and loads again.
    public func apply(_ filter: ArchiveFilter) async {
        guard filter != self.filter else { return }
        self.filter = filter
        await load()
    }

    public func clearFilters() async {
        await apply(ArchiveFilter())
    }

    func item(for document: DocumentSummary) -> Item {
        let row = DocumentsModel.row(for: document, persons: persons, labels: labels)
        let archive = document.archive
        let expired = archive.isExpired(on: today())
        let expiry: String? = archive.expiresOn.map { date in
            expired ? DocumentStrings.archiveExpired : String(format: DocumentStrings.archiveValidUntil, date.display)
        }
        return Item(row: row, isOwnDocument: document.isOwnDocument, expiry: expiry, isExpired: expired)
    }

    // MARK: - Filter choices

    /// The kinds with their counts, as the server counted them.
    public var kindChoices: [(DocumentKind, String)] {
        facets.kinds.compactMap { facet in
            guard let kind = DocumentKind(rawValue: facet.value) else { return nil }
            let word = kind == .document ? DocumentStrings.archiveKindDocument : DocumentStrings.archiveKindLetter
            return (kind, Self.counted(word, facet.count))
        }
    }

    public var typeChoices: [(String, String)] {
        facets.types.map { ($0.value, Self.counted(DocumentTypes.documentTypeLabel($0.value), $0.count)) }
    }

    public var senderChoices: [(String, String)] {
        facets.senders.filter { !$0.value.isEmpty }.map { ($0.value, Self.counted($0.value, $0.count)) }
    }

    public var yearChoices: [(Int, String)] {
        facets.years.compactMap { facet in Int(facet.value).map { ($0, Self.counted(facet.value, facet.count)) } }
    }

    public var personChoices: [(UUID, String)] {
        persons.filter { !$0.isArchived }.map { ($0.id, $0.displayName) }
    }

    public var labelChoices: [(UUID, String)] {
        labels.map { ($0.id, $0.name) }
    }

    static func counted(_ word: String, _ count: Int) -> String {
        String(format: DocumentStrings.archiveFacetCount, word, count)
    }
}
