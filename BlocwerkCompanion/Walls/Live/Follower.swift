import Foundation

/// A running `WallFollower` and how many pages use it.
struct Follower {
    let task: Task<Void, Never>
    var users: Int
}
