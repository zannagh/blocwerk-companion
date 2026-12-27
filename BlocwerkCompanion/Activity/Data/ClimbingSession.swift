import Foundation

/// The live climbing session of `GET /api/v1/sessions/active`: on a wall, in a gym, or in no place (by grade).
struct ClimbingSession: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    /// Nil for a session in a gym or in no place.
    let wallId: UUID?
    let startedAt: Date
    let endedAt: Date?
    /// The wall the session is on; nil from an instance that does not send it.
    var wallName: String? = nil
    var project = SessionProjectState.unsupported
    /// When inactivity would close it; nil when the instance does not say.
    var closesAt: Date? = nil
    /// The gym the session is in; nil on a wall and in no place.
    var gymId: UUID? = nil
    var gymName: String? = nil
    /// When a session added afterwards was opened for logging; nil when it is closed, or from an instance without this.
    var loggingOpenedAt: Date? = nil
    /// The activity of a past session open for logging, which "What you ticked" reads; nil from an instance that does not say.
    var activityId: UUID? = nil

    /// In no place: its climbs are logged by grade.
    var isByGrade: Bool {
        wallId == nil && gymId == nil
    }

    /// Where it is, as the web's session page says it; nil from an instance that does not name the wall.
    var placeName: String? {
        if wallId != nil {
            return wallName
        }
        return gymId == nil ? "By grade" : gymName
    }
}
