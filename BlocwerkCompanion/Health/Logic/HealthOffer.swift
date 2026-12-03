import Foundation

/// What an activity's page offers about Health.
enum HealthOffer: Equatable, Sendable {
    case nothing
    /// The length comes from Health; it can be undone.
    case applied
    /// Workouts that fit but were not applied by themselves.
    case choices([WorkoutSpan])
    /// Switched on, and no workout fits.
    case noWorkout
}
