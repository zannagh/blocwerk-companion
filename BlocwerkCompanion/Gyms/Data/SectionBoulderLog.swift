import Foundation

/// One of the reader's own logs of a section boulder.
struct SectionBoulderLog: Codable, Equatable, Identifiable, Sendable {
    let id: UUID
    let type: AscentType
    let timestamp: Date
    /// The time the person picked, the same wherever they read it.
    let timeIsWallClock: Bool?
    let laps: Int?
}
