import Foundation

/// Why an admin change did not happen, with the server's own sentence where it sent one.
enum WallAdminError: Error, Equatable, LocalizedError {
    case refused(String)
    /// 409 where a call asks to tell it apart: the state changed meanwhile; the instance's words.
    case conflict(String)
    /// 5xx: the instance broke on the way, so whether it happened is not known.
    case failed(String)
    case notAvailable
    case offline

    var errorDescription: String? {
        switch self {
        case .refused(let message), .conflict(let message), .failed(let message): message
        case .notAvailable: "This instance does not let the app change walls yet."
        case .offline: "The instance could not be reached. Try again when you are online."
        }
    }
}
