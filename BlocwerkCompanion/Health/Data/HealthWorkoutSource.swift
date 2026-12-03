import Foundation

/// Where climbing workouts come from: HealthKit (`HealthKitWorkoutSource`) or a fake in tests.
protocol HealthWorkoutSource: Sendable {
    var isAvailable: Bool { get }
    /// Shows Apple's permission sheet if it has not been answered. Apple does not say whether reading was allowed.
    func requestAccess() async throws
    /// Other apps' climbing workouts touching `interval`.
    func climbingWorkouts(in interval: DateInterval) async throws -> [HealthWorkout]
}
