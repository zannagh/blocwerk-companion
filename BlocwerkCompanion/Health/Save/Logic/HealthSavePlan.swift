import Foundation

/// Which activities are written as a workout, and when.
enum HealthSavePlan {
    static let shortest: TimeInterval = 600
    static let longest: TimeInterval = 86_400
    /// Time for a Watch to bring its own workout.
    static let patience: TimeInterval = 900

    /// Only an ended live session has times of its own: a forgotten one (closed automatically), a gym import and
    /// activities timed by Health or by their items alone never become one.
    static func step(for activity: HealthSyncActivity, now: Date, openSessionStart: Date?) -> HealthSaveStep {
        guard !activity.gymImport, activity.timeSource == "LiveSession" else {
            return .skip
        }
        guard let boulders = activity.boulderCount, let hangboard = activity.hangboardCount,
              let pullups = activity.pullupCount, let span = span(of: activity)
        else {
            return .wait(nil)
        }
        guard boulders > 0 || hangboard + pullups == 0, span.duration >= shortest, span.duration <= longest else {
            return .skip
        }
        if let openSessionStart, max(activity.lastEventAt, span.end) >= openSessionStart {
            return .wait(nil)
        }
        let due = span.end.addingTimeInterval(patience)
        return due > now ? .wait(due) : .write(span)
    }

    static func overlaps(_ span: DateInterval, _ others: [DateInterval]) -> Bool {
        others.contains { $0.start < span.end && $0.end > span.start }
    }

    /// Only the climber's own rating: never one that came from Health.
    static func effort(of activity: HealthSyncActivity) -> Int? {
        guard activity.effortSource == "User", let effort = activity.effort, EffortScale.range.contains(effort) else {
            return nil
        }
        return effort
    }

    static func sameTimes(_ workout: HealthOwnWorkout, _ span: DateInterval) -> Bool {
        abs(workout.start.timeIntervalSince(span.start)) < 1 && abs(workout.end.timeIntervalSince(span.end)) < 1
    }

    /// A typed length counts from the session's start.
    private static func span(of activity: HealthSyncActivity) -> DateInterval? {
        guard activity.durationIsManual else {
            return DateInterval(start: activity.start, end: max(activity.start, activity.end))
        }
        return activity.durationMinutes.map { DateInterval(start: activity.start, duration: max(0, Double($0) * 60)) }
    }
}
