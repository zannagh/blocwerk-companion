import Foundation

/// A workout to write: when and where it was, indoors, and its estimated energy. No heart rate or wall.
struct HealthWorkoutDraft: Hashable, Sendable {
    let sync: HealthSyncID
    let version: Int
    let start: Date
    let end: Date
    /// The device that wrote it (`HealthDeviceMark`); nil when it could not be read.
    var device: String? = nil
    /// Where it was climbed, so Health shows the local time.
    var timeZone = TimeZone.current.identifier
    /// Active energy in kcal (`ClimbingEnergyEstimate`); nil writes none.
    var energy: Double? = nil
}
