import Foundation

/// Who made a change, as the reader may see them.
struct FeedActor: Codable, Hashable, Sendable {
    /// The user, or nil when this reader may not see it.
    let id: UUID?
    let name: String
    let hasAvatar: Bool
    let avatarSha: String?
}
