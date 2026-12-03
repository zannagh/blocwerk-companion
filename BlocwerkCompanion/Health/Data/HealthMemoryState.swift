import Foundation

/// What this iPhone remembers about Health for one instance.
struct HealthMemoryState: Codable, Equatable, Sendable {
    var isOn = false
    /// Workouts the climber undid: never applied by themselves again.
    var declined: Set<UUID> = []
    /// Workouts whose effort rating was sent once, so a rating cleared in Blocwerk does not come back.
    var sentEfforts: Set<UUID> = []
}
