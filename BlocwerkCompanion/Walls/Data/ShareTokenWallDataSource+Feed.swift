import Foundation

/// The wall's feed, read with the token like its documents, so an open demo reloads when the instance refreshes it.
/// A share link has no reader of its own, so there are no own rows to poll.
extension ShareTokenWallDataSource: WallFeedSource {
    func changes(wallId: UUID, after: String?) async throws(FeedError) -> FeedChanges {
        guard wallId == self.wallId else {
            throw FeedError.refused(403)
        }
        return try await http.changes(wallId: wallId, after: after)
    }

    func myChanges(after: String?) async throws(FeedError) -> FeedChanges {
        throw FeedError.refused(403)
    }

    func stream(wallId: UUID, after: String?) -> AsyncThrowingStream<SSEEvent, any Error> {
        guard wallId == self.wallId else {
            return AsyncThrowingStream { $0.finish(throwing: FeedError.refused(403)) }
        }
        return http.stream(wallId: wallId, after: after)
    }
}
