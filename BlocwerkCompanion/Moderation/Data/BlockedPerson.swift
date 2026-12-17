import Foundation

/// One entry of `GET /api/v1/me/blocks`, newest first.
struct BlockedPerson: Codable, Hashable, Identifiable, Sendable {
    let userId: UUID
    let name: String
    let blockedAt: Date

    var id: UUID { userId }
}
