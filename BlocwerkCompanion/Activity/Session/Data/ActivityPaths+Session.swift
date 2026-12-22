import Foundation

extension ActivityPaths {
    /// A gym's session is ended and kept on the gym's routes; the others answer 404 for it.
    static func finishSession(_ live: ClimbingSession) -> String {
        "\(place(of: live))/finish"
    }

    static func sessionProject(_ id: UUID) -> String {
        "\(session(id))/project"
    }

    static func keepSession(_ live: ClimbingSession) -> String {
        "\(place(of: live))/keep"
    }

    static func rating(_ id: UUID) -> String {
        "\(activity(id))/rating"
    }

    private static func place(of live: ClimbingSession) -> String {
        live.gymId.map { "/api/v1/gyms/\(WallPaths.id($0))/sessions/\(WallPaths.id(live.id))" } ?? session(live.id)
    }

    private static func session(_ id: UUID) -> String {
        "\(sessions)/\(WallPaths.id(id))"
    }
}
