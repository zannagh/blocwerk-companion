import Foundation

/// A wall of a gym that the reader may open.
struct GymWall: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let photoSha256: String?
}
