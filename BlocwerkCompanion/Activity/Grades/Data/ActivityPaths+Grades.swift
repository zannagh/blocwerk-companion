import Foundation

extension ActivityPaths {
    static let gradeSessions = "\(sessions)/grades"
    static let pastSessions = "\(sessions)/past"

    static func gymSessions(_ gymId: UUID) -> String {
        "/api/v1/gyms/\(WallPaths.id(gymId))/sessions"
    }

    static func climbs(gymId: UUID?) -> String {
        gymId.map { "/api/v1/gyms/\(WallPaths.id($0))/ascents" } ?? "/api/v1/me/grade-ascents"
    }

    static func climb(_ id: UUID, gymId: UUID?) -> String {
        "\(climbs(gymId: gymId))/\(WallPaths.id(id))"
    }
}
