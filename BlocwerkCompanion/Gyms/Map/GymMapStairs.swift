import Foundation

/// Stairs: a rectangle around its middle `x`, `y`, turned `turn` degrees clockwise.
struct GymMapStairs: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let x: Double
    let y: Double
    let width: Double
    let height: Double
    let turn: Double
}
