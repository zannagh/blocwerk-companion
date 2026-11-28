import Foundation

/// `GET /api/me/cache-summary`: the reader's walls (as a member, never a share link).
struct CacheSummary: Codable, Hashable, Sendable {
    let wallsWith3d: Int
    let walls: [UUID]
}
