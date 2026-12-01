import Foundation

/// The archive and private letters.
extension FakeDocumentServer {
    public func onArchive(_ answer: @escaping @Sendable (URL, ArchiveFilter) throws -> [DocumentSummary]) {
        state.withLock { $0.archive = answer }
    }

    public func onArchiveFacets(_ answer: @escaping @Sendable (URL) throws -> ArchiveFacets) {
        state.withLock { $0.archiveFacets = answer }
    }

    public func onUpdateDetails(
        _ answer: @escaping @Sendable (URL, UUID, DocumentDetailsChange) throws -> DocumentDetail
    ) {
        state.withLock { $0.updateDetails = answer }
    }

    public func onSetVisibility(
        _ answer: @escaping @Sendable (URL, UUID, Bool, [UUID]) throws -> DocumentVisibility
    ) {
        state.withLock { $0.setVisibility = answer }
    }

    public func archive(filter: ArchiveFilter, in scope: DocumentScope) async throws -> [DocumentSummary] {
        try record(.archive(scope.url, filter), scope) { $0.archive }(scope.url, filter)
    }

    public func archiveFacets(in scope: DocumentScope) async throws -> ArchiveFacets {
        try record(.archiveFacets(scope.url), scope) { $0.archiveFacets }(scope.url)
    }

    public func updateDetails(
        _ id: UUID, change: DocumentDetailsChange, in scope: DocumentScope
    ) async throws -> DocumentDetail {
        try record(.updateDetails(scope.url, id, change), scope) { $0.updateDetails }(scope.url, id, change)
    }

    public func setVisibility(
        _ id: UUID, isPrivate: Bool, sharedUserIDs: [UUID], in scope: DocumentScope
    ) async throws -> DocumentVisibility {
        try record(.setVisibility(scope.url, id, isPrivate: isPrivate, sharedUserIDs), scope) {
            $0.setVisibility
        }(scope.url, id, isPrivate, sharedUserIDs)
    }
}
