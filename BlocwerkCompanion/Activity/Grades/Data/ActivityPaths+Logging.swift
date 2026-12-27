import Foundation

extension ActivityPaths {
    /// An instance without it answers 404: the way before was a session made in one go.
    static let openPastSession = "\(pastSessions)/open"
    /// 200 with the session that is open for logging, 404 when none is (and from an older instance).
    static let loggingSession = "\(sessions)/logging"

    static func finishLogging(_ id: UUID) -> String {
        "\(sessions)/\(WallPaths.id(id))/finish-logging"
    }
}
