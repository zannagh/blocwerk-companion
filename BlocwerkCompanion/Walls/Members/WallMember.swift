import Foundation

/// One member of `GET /api/v1/walls/{w}/members`, in join order.
struct WallMember: Codable, Hashable, Identifiable, Sendable {
    let userId: UUID
    let name: String
    /// `/api/users/{id}/avatar` (no key needed), or nil without a picture.
    let avatarUrl: String?
    /// `Admin`, `Moderator` or `Member`.
    let role: String
    let isOwner: Bool
    let joinedAt: Date

    var id: UUID { userId }

    /// What the badge says: Owner, else the role.
    var badge: String {
        isOwner ? "Owner" : role
    }
}
