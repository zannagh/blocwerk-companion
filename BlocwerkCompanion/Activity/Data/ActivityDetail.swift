import Foundation

/// `GET /api/v1/me/activities/{id}`.
struct ActivityDetail: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let startedAt: Date
    let durationMinutes: Int
    let durationIsManual: Bool
    let boulders: [BoulderAttemptSummary]
    let hangboard: [HangboardSession]
    let pullups: [PullupSession]
    let wallName: String?
    /// The TopLogger gym of an imported activity.
    var gymName: String? = nil
    var effort = ActivityEffort.unsupported
    /// `Events`, `LiveSession` or `Health`; nil from an instance without Health times.
    var timeSource: String? = nil
    var sessionRating = SessionRating.unsupported
    /// The sessions behind it; nil from an instance that does not say.
    var sessions: [ActivitySessionRef]? = nil
    /// The instance's own answer to "Tick climbs"; nil from one that does not say, then `canTickClimbs` decides.
    var offersTickClimbs: LenientFlag? = nil

    var isEmpty: Bool {
        boulders.isEmpty && hangboard.isEmpty && pullups.isEmpty
    }
}
