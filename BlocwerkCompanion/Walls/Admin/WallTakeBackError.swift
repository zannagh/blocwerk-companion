import Foundation

/// Why a wall was not emptied, or its update not undone. Without an answer nobody knows, and the person looks first:
/// the app never sends it again by itself.
enum WallTakeBackError {
    static func message(for error: any Error, failed: String) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.rateLimited, APIError.status(429): "Too many tries. Try again later."
        case APIError.unauthorized: "Sign in again to do this."
        case APIError.status(403), APIError.status(404): "You can't do this on this wall."
        case APIError.status: failed
        default: "No answer arrived, so this may or may not have happened. Look at the wall before you try again."
        }
    }
}
