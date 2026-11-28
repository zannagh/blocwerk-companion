import Foundation

/// The answer of `POST /api/v1/join/{token}`.
struct JoinedWall: Codable, Hashable, Sendable {
    let wallId: UUID
    let name: String
}
