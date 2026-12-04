import Foundation

/// A workout to write: when and where it was, indoors. No energy, heart rate or wall.
struct HealthWorkoutDraft: Hashable, Sendable {
    let sync: HealthSyncID
    let version: Int
    let start: Date
    let end: Date
    /// Where it was climbed, so Health shows the local time.
    var timeZone = TimeZone.current.identifier
}
