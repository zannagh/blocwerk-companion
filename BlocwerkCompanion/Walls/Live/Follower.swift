import Foundation

/// A running `WallFollower` and how many pages use it.
struct Follower {
    let id: UUID
    let task: Task<Void, Never>
    var users: Int
}
