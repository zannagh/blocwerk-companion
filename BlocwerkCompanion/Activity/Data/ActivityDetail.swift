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

    var isEmpty: Bool {
        boulders.isEmpty && hangboard.isEmpty && pullups.isEmpty
    }
}
