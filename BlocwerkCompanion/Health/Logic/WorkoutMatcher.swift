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
    /// open, one from well before Health was switched on here, and anything already as the workout says.
    static func updates(
        activities: [HealthSyncActivity], workouts: [HealthWorkout], memory: HealthMemoryState, openSessionStart: Date?
    ) -> [(update: HealthTimeUpdate, span: WorkoutSpan)] {
        let earliest = memory.onSince?.addingTimeInterval(-HealthSync.before) ?? .distantPast
        return activities.compactMap { activity in
            guard !activity.durationIsManual, !activity.gymImport,
                  // What was undone before a reinstall is forgotten, so older activities are only offered.
                  activity.usesHealth || activity.lastEventAt >= earliest,
                  openSessionStart.map({ activity.lastEventAt < $0 }) ?? true,
                  let span = span(for: activity, among: activities, workouts: workouts, memory: memory),
                  span.workoutIds.isDisjoint(with: memory.declined),
                  changes(activity, to: span, memory: memory)
            else {
                return nil
            }
            return (update(activity, span), span)
        }
    }

    /// The one picked by hand, else a single candidate that fits no other activity and covers the log.
    private static func span(
        for activity: HealthSyncActivity, among activities: [HealthSyncActivity], workouts: [HealthWorkout],
        memory: HealthMemoryState
    ) -> WorkoutSpan? {
        // Counted over all workouts: undoing one of two must not apply the other unasked.
        let found = candidates(for: activity, in: workouts)
        if let picked = memory.picked?[activity.id] {
            return found.first { !$0.workoutIds.isDisjoint(with: picked) }
        }
        guard found.count == 1, let span = found.first, coversLog(activity, span),
              !isShared(span, besides: activity, among: activities)
        else {
            return nil
        }
        return span
    }

    /// The share of the time between the first and last logged item a workout has to cover to be applied by itself:
    /// half of a short workout alone would let a warm-up replace a whole evening. Without this rule, drop the
    /// `coversLog` condition above.
    static let leastCovered = 0.5

    /// Counts what the workouts themselves cover, not the breaks between joined ones.
    private static func coversLog(_ activity: HealthSyncActivity, _ span: WorkoutSpan) -> Bool {
        let logged = activity.lastEventAt.timeIntervalSince(activity.startedAt)
        var covered: TimeInterval = 0
        var counted = activity.startedAt
        for workout in span.workouts {
            let end = min(workout.end, activity.lastEventAt)
            covered += max(0, end.timeIntervalSince(max(workout.start, counted)))
            counted = max(counted, end)
        }
        return logged < 60 || covered >= logged * leastCovered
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
