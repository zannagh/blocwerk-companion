import Foundation

/// A link made on the instance: `POST …/invite-link` (`…/join/{token}`, the same each time) or `POST …/visit-links`
/// (`…/visit/{token}`, one-time and read-only).
struct WallShareLink: Codable, Hashable, Sendable {
    let token: String
    let url: URL
    let expiresAt: Date?
}
