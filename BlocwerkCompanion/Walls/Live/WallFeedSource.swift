import Foundation

/// The live part of a wall source: the catch-up pages and the event stream. The fixtures have none.
protocol WallFeedSource: Sendable {
    /// One page of a wall's events after `after` (`/api/walls/{w}/changes`).
    func changes(wallId: UUID, after: String?) async throws(FeedError) -> FeedChanges

    /// One page of the reader's own rows across walls (`/api/v1/me/changes`).
    func myChanges(after: String?) async throws(FeedError) -> FeedChanges

    /// The wall's server-sent events after `after` (`/api/walls/{w}/feed/stream`), until the server closes it.
    func stream(wallId: UUID, after: String?) -> AsyncThrowingStream<SSEEvent, any Error>
}
