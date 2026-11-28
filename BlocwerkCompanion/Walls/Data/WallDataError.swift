import Foundation

enum WallDataError: Error, Equatable, LocalizedError {
    /// The instance refused the reader (no session or key that may read wall data yet).
    case unauthorized
    /// The wall or one of its documents is not there (or not for this reader).
    case notFound(String)
    case http(Int)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            "This instance does not let the app read walls yet."
        case .notFound:
            "This wall is not available."
        case .http(let status):
            "The instance answered \(status)."
        }
    }
}
