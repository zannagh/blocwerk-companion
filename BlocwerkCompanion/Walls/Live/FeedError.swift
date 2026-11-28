import Foundation

/// Why a feed request did not answer.
enum FeedError: Error, Equatable {
    /// 401 (signed out), 403 (not the reader's wall) or 410 (gone): following stops.
    case refused(Int)
    /// 429, with the server's `Retry-After` seconds.
    case rateLimited(Double?)
    /// Another status.
    case http(Int)
    /// The instance could not be reached.
    case network
}
