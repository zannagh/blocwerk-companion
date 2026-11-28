import Foundation

/// Where a `WallFollower` is: its cursor and its failures in a row.
struct FollowState: Sendable {
    var cursor: String?
    var networkFailures = 0
    var refusedStreams = 0
    /// The last stream delivered an event before it ended.
    var delivered = false
    /// `/changes` answered since the last stream attempt.
    var changesAnswered = false

    mutating func reached() {
        networkFailures = 0
        changesAnswered = true
    }
}
