import Foundation

/// A workout's times for one activity: all that is sent from Health.
struct HealthTimeUpdate: Hashable, Sendable {
    let activityId: UUID
    let revision: Int
    let start: Date
    let end: Date
    var effort: Int? = nil

    /// What was sent and what stood in its way: it changes with the activity, the workout, or an activity at that time.
    func signature(among activities: [HealthSyncActivity]) -> String {
        let nearby = activities
            .filter { $0.id != activityId && $0.start < end && $0.end > start }
            .map { "\($0.id):\($0.revision)" }
            .sorted()
        let own = "\(revision) \(start.timeIntervalSince1970) \(end.timeIntervalSince1970) \(effort ?? 0)"
        return ([own] + nearby).joined(separator: " ")
    }
}
