import Foundation

/// One wall of `GET /api/v1/me/walls` (device key only): the web app's My Walls list, in its order.
struct MeWall: Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let memberCount: Int
    let hasPhoto: Bool
    /// The card photo, read as `/a/{photoSha}/640`.
    let photoSha: String?
    /// `Admin`, `Moderator` or `Member`; absent from an instance that does not send it yet.
    var role: String?
    var isOwner: Bool?

    /// Admins and moderators may see the cross-panel link state; nil when the instance sends no role.
    var mayEditHolds: Bool? {
        role.map { $0 == "Admin" || $0 == "Moderator" }
    }
}
