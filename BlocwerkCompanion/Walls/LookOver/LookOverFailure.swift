import Foundation

/// What the look-over says when the instance could not be read or did not take an answer.
enum LookOverFailure {
    static let unknown = "It is not known whether the answer arrived. Pull down to read the findings again."

    static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.status(409): "Some of these were answered meanwhile. The list was read again; check what is left."
        case APIError.unauthorized: "This device was signed out. Sign in again to look over the wall."
        case APIError.status(403): "You may not look over this wall."
        case APIError.status(404): "This instance does not let the app look over walls yet."
        default: "Could not reach the instance. Check your connection and try again."
        }
    }

    /// On the look-over itself a 401 is silent: it already signed this device out, and the app shows sign-in.
    static func shown(for error: any Error) -> String? {
        (error as? APIError) == .unauthorized ? nil : message(for: error)
    }
}
