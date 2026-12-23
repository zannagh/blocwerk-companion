import Foundation

/// Why a session that could be a workout of its own is not written.
enum HealthSaveHold: String, Codable, Sendable {
    /// Health shows no workout of any other source: reading may be refused, so a duplicate cannot be ruled out.
    case cantSeeOthers
    /// Another source's climbing workout shares time with it.
    case otherWorkout
    /// The climber deleted it in Health.
    case deletedInHealth
    /// This iPhone did not note the session as ended or added here: only the device that ends or adds one saves it.
    case notEndedHere
    /// From before "Save to Health" was switched on.
    case beforeSwitchOn
    /// A workout this app wrote for another account or instance covers the time.
    case ownWorkout
}
