import Foundation

/// One wall of `GET /api/v1/me/walls` (device key only): the web app's My Walls list, in its order.
struct MeWall: Codable, Hashable, Sendable {
    let id: UUID
    let name: String
    let memberCount: Int
    let hasPhoto: Bool
    /// The card photo, read as `/a/{photoSha}/640`.
    let photoSha: String?
}
