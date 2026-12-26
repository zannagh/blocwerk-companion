import Foundation

/// A wall line, open; it may end where it began.
struct GymMapWall: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let points: [GymMapPoint]
}
