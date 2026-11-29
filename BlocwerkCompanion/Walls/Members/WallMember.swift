import Foundation

/// One member of `GET /api/v1/walls/{w}/members`, in join order.
struct WallMember: Codable, Hashable, Identifiable, Sendable {
    let userId: UUID
    let name: String
    /// `/api/users/{id}/avatar` (no key needed), or nil without a picture.
    let avatarUrl: String?
    /// `Admin`, `Moderator`, `Member` or `Guest` (read-only).
    let role: String
    let isOwner: Bool
    let joinedAt: Date
    /// True for a hidden account, which the instance lists for wall admins only; absent from an older server.
    var isHidden: Bool?

    var id: UUID { userId }

    /// True when climbers do not see this account: it counts in no total and is offered in no picker.
    var isHiddenAccount: Bool {
        isHidden == true
    }

    /// What the badge says: Owner, else the role.
    var badge: String {
        isOwner ? "Owner" : role
    }
}
