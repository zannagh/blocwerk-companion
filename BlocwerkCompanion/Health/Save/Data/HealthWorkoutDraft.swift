import Foundation

/// A workout to write: no energy, heart rate or wall, only when it was.
struct HealthWorkoutDraft: Hashable, Sendable {
    let sync: HealthSyncID
    let version: Int
    let start: Date
    let end: Date
}
