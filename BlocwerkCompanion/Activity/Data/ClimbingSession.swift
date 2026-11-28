import Foundation

/// The live climbing session of `GET /api/v1/me/sessions/active`.
struct ClimbingSession: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    let wallId: UUID
    let startedAt: Date
    let endedAt: Date?
    /// The wall the session is on; nil from an instance that does not send it.
    var wallName: String? = nil
}
