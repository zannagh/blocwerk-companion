import Foundation

/// The sentence a failed save shows. The sets stay on the screen and in the draft store.
enum TrainingSaveError {
    static func message(for error: any Error) -> String {
        if case APIError.unauthorized = error {
            return "You were signed out. Your sets are kept: sign in and save again."
        }
        return "Could not save the session. Your sets are kept; check your connection and try again."
    }
}
