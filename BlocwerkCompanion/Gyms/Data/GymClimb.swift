import Foundation

/// One of the reader's own climbs in a gym. The grade is always Font.
struct GymClimb: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let grade: String
    let type: AscentType
    let loggedAt: Date
}
