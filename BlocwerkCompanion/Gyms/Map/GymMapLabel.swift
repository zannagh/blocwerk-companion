import Foundation

/// A word on the floor, such as "Entrance".
struct GymMapLabel: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let text: String
    let x: Double
    let y: Double
}
