import Foundation

/// A session ended on this iPhone. Only the iPhone that ended a session saves it, so a second iPhone or iPad on the same
/// account never writes it again, nor brings back what the climber deleted on the other one.
struct HealthEndedSession: Codable, Equatable, Sendable {
    let start: Date
    let end: Date
    /// The activity it became, when the instance said.
    var activity: UUID? = nil

    /// Whether `activity` is this session: by its id, or by its first logged item falling inside it, or, with
    /// `byTimes`, by the times of the ended sessions it took on sharing time with it. An item logged before Start, or an
    /// earlier visit the same day, makes the activity begin before the session; its session times still cover it.
    func became(_ activity: HealthSyncActivity, byTimes: Bool = true) -> Bool {
        if self.activity == activity.id {
            return true
        }
        guard self.activity == nil else {
            return false
        }
        let startedInside = activity.startedAt >= start.addingTimeInterval(-60) && activity.startedAt <= end
        return startedInside || (byTimes && sharesTime(with: activity))
    }

    /// Whether the times of the ended sessions `activity` took on share time with this one.
    func sharesTime(with activity: HealthSyncActivity) -> Bool {
        activity.timeSource == "LiveSession" && activity.start < end && activity.end > start
    }
}

extension HealthEndedSession {
    /// How far the server's clock may run behind this iPhone's.
    static let clockSlack: TimeInterval = 30

    /// The session `done` ended, if this call closed it. The server answers a repeated finish the same way, so an answer
    /// for a session ended earlier, elsewhere, is not this iPhone's.
    static func closed(by done: SessionFinish, askedAt: Date) -> HealthEndedSession? {
        guard let endedAt = done.session.endedAt, endedAt >= askedAt.addingTimeInterval(-clockSlack) else {
            return nil
        }
        return HealthEndedSession(start: done.session.startedAt, end: endedAt, activity: done.activity?.id)
    }

    /// Tells "Save to Health" that this iPhone closed a session.
    @MainActor
    func post() {
        NotificationCenter.default.post(name: .climbingSessionEnded, object: self)
    }
}

extension Notification.Name {
    /// Posted with a `HealthEndedSession` when this iPhone ended a session.
    static let climbingSessionEnded = Notification.Name("climbingSessionEnded")
}
