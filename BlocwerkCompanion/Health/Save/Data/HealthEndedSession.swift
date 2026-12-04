import Foundation

/// A session ended on this iPhone. Only the iPhone that ended a session saves it, so a second iPhone or iPad on the same
/// account never writes it again, nor brings back what the climber deleted on the other one.
struct HealthEndedSession: Codable, Equatable, Sendable {
    let start: Date
    let end: Date
    /// The activity it became, when the instance said.
    var activity: UUID? = nil

    /// Whether `activity` is this session: by its id, or by its first logged item falling inside it.
    func became(_ activity: HealthSyncActivity) -> Bool {
        if self.activity == activity.id {
            return true
        }
        return self.activity == nil && activity.startedAt >= start.addingTimeInterval(-60) && activity.startedAt <= end
    }
}

extension Notification.Name {
    /// Posted with a `HealthEndedSession` when this iPhone ended a session.
    static let climbingSessionEnded = Notification.Name("climbingSessionEnded")
}
