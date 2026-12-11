import Foundation

/// The update review's failures in words.
enum UpdateReviewErrors {
    static func message(for error: any Error) -> String? {
        switch error {
        case APIError.unauthorized: nil // The app already shows sign-in.
        case APIError.rejected(let message): message
        case APIError.status(403): "Only the wall's admins can review and apply an update."
        case APIError.status(404): "The update is not waiting for its review any more. Pull to read it again."
        case APIError.status(409): "The update changed meanwhile. It was read again; check what is left."
        case APIError.rateLimited: "Too many requests. Wait a moment and try again."
        default: "Could not reach the instance. Check your connection and try again."
        }
    }
}
