import Foundation
@testable import Blocwerk

final class FakeHealthWorkoutSource: HealthWorkoutSource, @unchecked Sendable {
    var isAvailable = true
    var workouts: [HealthWorkout] = []
    private(set) var accessRequests = 0

    func requestAccess() async throws {
        accessRequests += 1
    }

    func climbingWorkouts(in interval: DateInterval) async throws -> [HealthWorkout] {
        workouts.filter { $0.end >= interval.start && $0.start <= interval.end }
    }
}
