import Foundation

/// One row of `GET /api/v1/me/activities`: a gap-clustered session, newest first.
struct ActivitySummary: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let date: CalendarDay
    let startedAt: Date
    let durationMinutes: Int
    let boulderCount: Int
    let hangboardCount: Int
    let pullupCount: Int
    let wallName: String?
    /// The TopLogger gym of an imported activity.
    var gymName: String? = nil
    var effort = ActivityEffort.unsupported
    /// How good the session was, 1 to 5 stars.
    var sessionRating = SessionRating.unsupported
}
