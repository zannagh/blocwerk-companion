import Foundation

/// The sentence a failed load or save shows.
enum ActivityError {
    static func message(for error: any Error, doing action: String) -> String {
        if error is DecodingError {
            return "The instance sent data this app cannot read. Update the app."
        }
        if case APIError.status(let status) = error, status == 403 {
            return "Not allowed to \(action)."
        }
        return "Could not \(action). Check your connection and try again."
    }
}
