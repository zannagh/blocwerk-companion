import Foundation

/// Why an admin change did not happen, with the server's own sentence where it sent one.
enum WallAdminError: Error, Equatable, LocalizedError {
    case refused(String)
    case notAvailable
    case offline

    var errorDescription: String? {
        switch self {
        case .refused(let message): message
        case .notAvailable: "This instance does not let the app change walls yet."
        case .offline: "The instance could not be reached. Try again when you are online."
        }
    }
}
