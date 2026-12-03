import Foundation

/// One workout, or several close together taken as one visit.
struct WorkoutSpan: Hashable, Identifiable, Sendable {
    let workouts: [HealthWorkout]
    let start: Date
    let end: Date

    var id: UUID { workouts[0].id }
    var workoutIds: Set<UUID> { Set(workouts.map(\.id)) }
    /// The rating of the latest rated workout.
    var effort: Int? { workouts.reversed().compactMap(\.effort).first }
    var effortUnreadable: Bool { workouts.contains(where: \.effortUnreadable) }

    /// What the instance accepts as one activity's times.
    var isPlausible: Bool {
        let length = end.timeIntervalSince(start)
        return length >= 60 && length <= 86_400
    }

    /// Workouts less than `gap` apart become one span.
    static func joining(_ workouts: [HealthWorkout], gap: TimeInterval = 1_800) -> [WorkoutSpan] {
        var spans: [WorkoutSpan] = []
        for workout in workouts.sorted(by: { $0.start < $1.start }) {
            if let last = spans.last, workout.start.timeIntervalSince(last.end) < gap {
                spans[spans.count - 1] = WorkoutSpan(
                    workouts: last.workouts + [workout], start: last.start, end: max(last.end, workout.end))
            } else {
                spans.append(WorkoutSpan(workouts: [workout], start: workout.start, end: workout.end))
            }
        }
        return spans
    }
}
