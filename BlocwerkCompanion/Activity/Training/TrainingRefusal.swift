import Foundation

/// The instance answered, and it will never take this state of the session: sending the same again changes nothing.
struct TrainingRefusal: Error, Equatable {
    /// The instance's own sentence, or what its answer means.
    let reason: String
    /// Deleted elsewhere: the instance takes no other state of it either, whatever is changed.
    var isGone = false

    init(reason: String, isGone: Bool = false) {
        self.reason = reason
        self.isGone = isGone
    }

    /// Nil for everything that may go away by itself: no connection, signed out, too many requests, a server error, and
    /// the 404 and 405 of an instance without the route.
    init?(_ error: any Error) {
        switch error {
        case APIError.rejected(let message): reason = message
        case APIError.status(400), APIError.status(422): reason = "Something in it is not allowed."
        case APIError.status(410):
            reason = "It was deleted, on the website or on another device."
            isGone = true
        default: return nil
        }
    }
}
