import Foundation

/// The "Save to Health" switch of one account, and what was written under it.
struct HealthSaveState: Codable, Equatable, Sendable {
    var isOn = false
    /// The start of the day it was switched on: earlier sessions are never written.
    var since: Date?
    /// The climber said they record no workouts elsewhere, so seeing none is no reason to hold back.
    var hasNoOtherWorkouts = false
    var records: [UUID: HealthSaveRecord] = [:]

    /// Off, with the records kept: what was written or deleted is neither doubled nor brought back later.
    mutating func switchOff() {
        isOn = false
        since = nil
        hasNoOtherWorkouts = false
    }
}
