import Foundation

enum WallDataError: Error, Equatable, LocalizedError {
    /// The instance refused the reader's key (the client has signed out).
    case unauthorized
    /// The wall or one of its documents is not there, or not for this reader.
    case notFound(String)
    case http(Int)
    /// A content-addressed response whose bytes do not hash to its name; it is not used or kept.
    case integrity(String)

    var errorDescription: String? {
        switch self {
        case .unauthorized:
            "This device was signed out. Sign in again to see your walls."
        case .notFound:
            "This wall is not available."
        case .http(403):
            "You don't have access to this page. Your account isn't allowed to open it. If you think it should be, ask "
                + "the person who runs this Blocwerk."
        case .http(let status):
            "The instance answered \(status)."
        case .integrity:
            "The instance sent a damaged file. Try again."
        }
    }
}
