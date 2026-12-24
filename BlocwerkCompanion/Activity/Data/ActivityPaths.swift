import Foundation

/// The instance's `/api/v1/me` routes behind the Activity tab.
enum ActivityPaths {
    static let progression = "/api/v1/me/progression"
    static let activities = "/api/v1/me/activities"
    /// The live session wherever it is; an instance without this route answers 404, as for "none".
    static let anyActiveSession = "/api/v1/sessions/active"
    /// The live session on a wall only, from every instance.
    static let activeSession = "/api/v1/me/sessions/active"
    static let sessions = "/api/v1/me/sessions"
    static let endSession = "/api/v1/me/sessions/end"
    static let hangboard = "/api/v1/me/training/hangboard"
    static let pullups = "/api/v1/me/training/pullups"
    /// The grid's longest range the server allows (260 weeks).
    static let gridWeeks = 260

    static let avatar = "/api/v1/me/avatar"

    /// The caller's average effort and load; an instance without the route answers 404.
    static let effortStatistics = "/api/v1/me/effort-statistics"
    /// Whether ratings from Apple Health count in the effort statistics.
    static let ratingsCount = "/api/v1/me/health/ratings-count"

    static func day(_ day: CalendarDay) -> String {
        "/api/v1/me/days/\(day.text)"
    }

    /// One of the caller's activities: read, edited and deleted here (a delete answers 204; 404 when it is not theirs,
    /// 404 or 405 from an instance older than the route).
    static func activity(_ id: UUID) -> String {
        "\(activities)/\(WallPaths.id(id))"
    }

    static func grid(weeks: Int) -> String {
        "/api/v1/me/activity-grid?weeks=\(weeks)"
    }

    /// The years with any activity, oldest first (the web's year selector).
    static let activityYears = "/api/v1/me/activity-years"

    /// One calendar year's grid, padded to whole Sunday-started weeks.
    static func grid(year: Int) -> String {
        "/api/v1/me/activity-grid/\(year)"
    }

    /// A session by the key this app made for it, while its sets are being saved.
    static func training(_ kind: TrainingKind, key: UUID) -> String {
        "\(kind == .hangboard ? hangboard : pullups)/by-key/\(WallPaths.id(key))"
    }

    static func hangboard(_ id: UUID) -> String {
        "\(hangboard)/\(WallPaths.id(id))"
    }

    static func pullups(_ id: UUID) -> String {
        "\(pullups)/\(WallPaths.id(id))"
    }
}
