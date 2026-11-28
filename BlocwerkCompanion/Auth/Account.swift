import Foundation

/// `GET /api/v1/me/account`: who the key belongs to.
struct Account: Decodable, Equatable, Sendable {
    let id: UUID
    let displayName: String
    let email: String?
    /// Relative, for example `/api/v1/me/avatar`; nil when the account has no picture.
    let avatarUrl: String?
    let keyName: String
}
