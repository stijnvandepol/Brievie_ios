import BrievieScan
import Foundation

/// The upload queue of the demo. A scan can be made and checked as usual, but saving it ends in "Demo": nothing is
/// written to the disk and nothing is sent anywhere.
public struct DemoUploadQueue: UploadQueue {
    public init() {}

    public func enqueue(pages: [ScannedPage], workspaceID: UUID) async throws(UploadQueueError) -> UploadItem {
        throw .demo
    }

    public func enqueue(
        pages: [ScannedPage], workspaceID: UUID, document: OwnDocumentUpload?
    ) async throws(UploadQueueError) -> UploadItem {
        throw .demo
    }

    public func items() async -> [UploadItem] { [] }
    public func retry(_ id: UUID) async {}
    public func delete(_ id: UUID) async {}
    public func removeAll() async throws {}

    public func progressUpdates() async -> AsyncStream<[UUID: Double]> {
        AsyncStream { $0.finish() }
    }

    public func takeRemovedUnreadableCount() async -> Int { 0 }
}
