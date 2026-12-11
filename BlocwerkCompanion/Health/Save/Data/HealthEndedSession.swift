import Foundation

/// A session ended on this iPhone. Only the iPhone that ended a session saves it, so a second iPhone or iPad on the same
/// account never writes it again, nor brings back what the climber deleted on the other one.
struct HealthEndedSession: Codable, Equatable, Sendable {
    let start: Date
    let end: Date
    /// The activity it became, when the instance said.
    var activity: UUID? = nil
    /// The attempts logged in it, when the instance said.
    var logged: Int? = nil
    /// The climber's own count of attempts, asked for when it ended; nil when skipped.
    var attempts: Int? = nil
    /// Whether the count was given after its workout may have been written, and the new version that writes it again
    /// is still to be asked for; noted with the count, so that the ask outlives the app being closed. Nil once asked.
    var rewriteAsked: Bool? = nil

    /// Whether `activity` is this session: by its id, or by its first logged item falling inside it, or by its times
    /// lying inside this session's. An item logged before Start makes the activity begin before the session, which the
    /// server then stretches over; an activity spanning two sessions lies inside neither.
    func became(_ activity: HealthSyncActivity) -> Bool {
        if self.activity == activity.id {
            return true
        }
        guard self.activity == nil else {
            return false
        }
        let startedInside = activity.startedAt >= start.addingTimeInterval(-60) && activity.startedAt <= end
        return startedInside || holds(activity)
    }

    /// Whether the times of the ended sessions `activity` took on lie inside this one, give or take a minute at the start
    /// and `endSlack` at the end, as the activity's end is the server's clock and this one's the iPhone's.
    func holds(_ activity: HealthSyncActivity) -> Bool {
        activity.timeSource == "LiveSession" && activity.start >= start.addingTimeInterval(-60)
            && activity.end <= end.addingTimeInterval(Self.endSlack)
    }
}

extension HealthEndedSession {
    /// How far the server's clock may run ahead of this iPhone's when matching an activity's end to a noted session's.
    static let endSlack: TimeInterval = 300

    /// How far the server's clock may run behind this iPhone's.
    static let clockSlack: TimeInterval = 30

    /// The session `done` ended, if this call closed it. The server answers a repeated finish the same way, so an answer
    /// for a session ended earlier, elsewhere, is not this iPhone's.
    static func closed(by done: SessionFinish, askedAt: Date) -> HealthEndedSession? {
        guard let endedAt = done.session.endedAt, endedAt >= askedAt.addingTimeInterval(-clockSlack) else {
            return nil
        }
        return HealthEndedSession(
            start: done.session.startedAt, end: endedAt, activity: done.activity?.id,
            logged: done.activity.map { $0.boulders.reduce(0) { $0 + $1.attemptCount } })
    }

    /// The same session, whatever was learnt about it since.
    func isSame(as other: HealthEndedSession) -> Bool {
        start == other.start && end == other.end
    }

    /// Tells "Save to Health" that this iPhone closed a session.
    @MainActor
    func post() {
        NotificationCenter.default.post(name: .climbingSessionEnded, object: self)
    }
}

extension HealthEndedSession: Identifiable {
    var id: Date { end }
}

extension Notification.Name {
    /// Posted with a `HealthEndedSession` when this iPhone ended a session.
    static let climbingSessionEnded = Notification.Name("climbingSessionEnded")
}
