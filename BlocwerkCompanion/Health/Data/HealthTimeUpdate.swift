import Foundation

/// A workout's times for one activity: all that is sent from Health.
struct HealthTimeUpdate: Hashable, Sendable {
    let activityId: UUID
    let revision: Int
    let start: Date
    let end: Date
    var effort: Int? = nil
}
