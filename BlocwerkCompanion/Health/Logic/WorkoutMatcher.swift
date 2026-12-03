import Foundation

/// Which workout belongs to which activity. A clear match always sets the activity's times; anything unclear is left
/// for the climber to pick on the activity's page.
enum WorkoutMatcher {
    /// Overlapping by half of the shorter one; an activity with a single moment has to lie inside the workout. A gym
    /// import knows only its date.
    static func matches(_ activity: HealthSyncActivity, _ workout: HealthWorkout) -> Bool {
        if activity.gymImport {
            var utc = Calendar(identifier: .gregorian)
            utc.timeZone = .gmt
            return utc.isDate(activity.startedAt, inSameDayAs: workout.start)
        }
        let span = ownSpan(of: activity)
        if span.duration < 60 {
            return workout.start <= span.start && span.start <= workout.end
        }
        let overlap = min(span.end, workout.end).timeIntervalSince(max(span.start, workout.start))
        return overlap > 0 && overlap >= min(span.duration, workout.duration) / 2
    }

    static func candidates(for activity: HealthSyncActivity, in workouts: [HealthWorkout]) -> [WorkoutSpan] {
        WorkoutSpan.joining(workouts.filter { matches(activity, $0) }).filter(\.isPlausible)
    }

    /// The changes to send without asking. Left alone: a typed length, a gym import, an activity of the session still
    /// open, more than one candidate, a workout that fits two activities, and anything already as the workout says.
    static func updates(
        activities: [HealthSyncActivity], workouts: [HealthWorkout], memory: HealthMemoryState, openSessionStart: Date?
    ) -> [(update: HealthTimeUpdate, span: WorkoutSpan)] {
        return activities.compactMap { activity in
            guard !activity.durationIsManual, !activity.gymImport,
                  openSessionStart.map({ activity.lastEventAt < $0 }) ?? true
            else {
                return nil
            }
            // Counted over all workouts: undoing one of two must not apply the other unasked.
            let found = candidates(for: activity, in: workouts)
            guard found.count == 1, let span = found.first, span.workoutIds.isDisjoint(with: memory.declined),
                  !isShared(span, besides: activity, among: activities),
                  changes(activity, to: span, memory: memory)
            else {
                return nil
            }
            return (update(activity, span), span)
        }
    }

    static func update(_ activity: HealthSyncActivity, _ span: WorkoutSpan) -> HealthTimeUpdate {
        HealthTimeUpdate(
            activityId: activity.id, revision: activity.revision, start: span.start, end: span.end,
            effort: effort(for: activity, from: span))
    }

    /// Sending no rating removes a Health rating, so one that could not be read is sent as the instance has it.
    private static func effort(for activity: HealthSyncActivity, from span: WorkoutSpan) -> Int? {
        guard span.effortUnreadable else {
            return span.effort
        }
        return activity.effortSource == "Health" ? activity.effort : nil
    }

    /// The activity's logged items, widened by an ended session's times.
    private static func ownSpan(of activity: HealthSyncActivity) -> DateInterval {
        var start = activity.startedAt
        var end = activity.lastEventAt
        if !activity.usesHealth {
            start = min(start, activity.start)
            end = max(end, activity.end)
        }
        return DateInterval(start: start, end: max(start, end))
    }

    private static func isShared(
        _ span: WorkoutSpan, besides activity: HealthSyncActivity, among activities: [HealthSyncActivity]
    ) -> Bool {
        activities.contains { other in
            other.id != activity.id && !other.gymImport && span.workouts.contains { matches(other, $0) }
        }
    }

    private static func changes(_ activity: HealthSyncActivity, to span: WorkoutSpan, memory: HealthMemoryState) -> Bool {
        let sameTimes = activity.usesHealth && sameSecond(activity.start, span.start) && sameSecond(activity.end, span.end)
        guard sameTimes else {
            return true
        }
        if span.effortUnreadable || activity.effortSource == "User" || activity.effort == span.effort {
            return false
        }
        return activity.effort != nil || !span.workoutIds.isSubset(of: memory.sentEfforts)
    }

    private static func sameSecond(_ left: Date, _ right: Date) -> Bool {
        left.timeIntervalSince1970.rounded(.down) == right.timeIntervalSince1970.rounded(.down)
    }
}
