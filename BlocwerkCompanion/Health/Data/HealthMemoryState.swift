import Foundation

/// What this iPhone remembers about Health for one instance.
struct HealthMemoryState: Codable, Equatable, Sendable {
    var isOn = false
    /// Workouts the climber undid: never applied by themselves again.
    var declined: Set<UUID> = []
    /// Workouts whose effort rating was sent once, so a rating cleared in Blocwerk does not come back.
    var sentEfforts: Set<UUID> = []
    // Optional, so a file written by an earlier version still reads.
    /// When it was switched on here; after a reinstall this is later than the account's opt-in.
    var onSince: Date? = nil
    /// The `since` of the account's opt-in as last seen.
    var optedIn: Date? = nil
    /// Switched off here while the instance could not be told.
    var pendingOff: Bool? = nil
    /// Activities whose workouts the climber picked by hand: only those are followed.
    var picked: [UUID: Set<UUID>]? = nil
    /// What the instance refused, per activity, so the same is not sent again.
    var refused: [UUID: String]? = nil
}
