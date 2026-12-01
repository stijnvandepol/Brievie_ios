import Foundation

/// The archive and private letters.
extension WorkspaceDocuments {
    /// "Archief": reviewed letters and own documents, newest first.
    public func archive(filter: ArchiveFilter) async throws(DocumentsError) -> [DocumentSummary] {
        try await perform { try await server.archive(filter: filter, in: $0) }
    }

    public func archiveFacets() async throws(DocumentsError) -> ArchiveFacets {
        try await perform { try await server.archiveFacets(in: $0) }
    }

    public func updateDetails(
        _ id: UUID, change: DocumentDetailsChange
    ) async throws(DocumentsError) -> DocumentDetail {
        try await perform { try await server.updateDetails(id, change: change, in: $0) }
    }

    /// "Privé maken" or "Niet meer privé"; the shares become exactly `sharedUserIDs`.
    public func setVisibility(
        _ id: UUID, isPrivate: Bool, sharedUserIDs: [UUID]
    ) async throws(DocumentsError) -> DocumentVisibility {
        try await perform {
            try await server.setVisibility(id, isPrivate: isPrivate, sharedUserIDs: sharedUserIDs, in: $0)
        }
    }
}
