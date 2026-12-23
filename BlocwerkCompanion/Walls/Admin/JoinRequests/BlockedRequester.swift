import Foundation

/// An account that may not ask this wall again (`GET …/access-requests/blocked`): never its e-mail and never its id.
struct BlockedRequester: Codable, Hashable, Identifiable, Sendable {
    /// The blocked request.
    let id: UUID
    let name: String
    let accountAgeDays: Int
    let blockedAt: Date?
}
