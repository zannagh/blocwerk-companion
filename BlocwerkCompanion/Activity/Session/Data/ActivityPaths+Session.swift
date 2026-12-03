import Foundation

extension ActivityPaths {
    static func finishSession(_ id: UUID) -> String {
        "\(session(id))/finish"
    }

    static func sessionProject(_ id: UUID) -> String {
        "\(session(id))/project"
    }

    static func keepSession(_ id: UUID) -> String {
        "\(session(id))/keep"
    }

    static func rating(_ id: UUID) -> String {
        "\(activity(id))/rating"
    }

    private static func session(_ id: UUID) -> String {
        "\(sessions)/\(WallPaths.id(id))"
    }
}
