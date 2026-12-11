import Foundation

/// The answer to `POST /api/v1/walls`: the wall that was made (or, for a replayed request, the one made first).
struct WallCreated: Codable, Equatable, Sendable {
    let wallId: UUID
    let name: String
    let description: String?
    let angle: Int
}
