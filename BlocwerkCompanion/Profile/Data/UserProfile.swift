import Foundation

/// `GET /api/v1/users/{id}`: another member's identity card and progression, for someone who shares a wall with them.
struct UserProfile: Codable, Equatable, Sendable {
    let id: UUID
    let name: String
    /// `User`, `Admin` or `Guest`.
    let role: String
    let memberSince: Date
    /// `/api/users/{id}/avatar` (no key needed), or nil without a picture.
    let avatarUrl: String?
    let progression: Progression
}
