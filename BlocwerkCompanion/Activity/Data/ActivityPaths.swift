import Foundation

/// The instance's `/api/v1/me` routes behind the Activity tab.
enum ActivityPaths {
    static let progression = "/api/v1/me/progression"
    static let activities = "/api/v1/me/activities"
    static let activeSession = "/api/v1/me/sessions/active"
    static let sessions = "/api/v1/me/sessions"
    static let endSession = "/api/v1/me/sessions/end"
    static let hangboard = "/api/v1/me/training/hangboard"
    static let pullups = "/api/v1/me/training/pullups"
    /// The grid's longest range the server allows (260 weeks).
    static let gridWeeks = 260

    static let avatar = "/api/v1/me/avatar"

    static func day(_ day: CalendarDay) -> String {
        "/api/v1/me/days/\(day.text)"
    }

    /// Deletes one of the caller's activities (204; 404 when it is not theirs or the instance is older).
    static func deleteActivity(_ id: UUID) -> String {
        "/api/v1/activities/\(WallPaths.id(id))"
    }

    static func activity(_ id: UUID) -> String {
        "\(activities)/\(WallPaths.id(id))"
    }

    static func grid(weeks: Int) -> String {
        "/api/v1/me/activity-grid?weeks=\(weeks)"
    }

    static func hangboard(_ id: UUID) -> String {
        "\(hangboard)/\(WallPaths.id(id))"
    }

    static func pullups(_ id: UUID) -> String {
        "\(pullups)/\(WallPaths.id(id))"
    }
}
