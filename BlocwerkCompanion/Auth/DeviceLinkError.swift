import Foundation

/// Why signing in did not finish. `message` is what the sign-in screen shows; nil means nothing
/// went wrong that the user needs to hear about.
enum DeviceLinkError: Error, Equatable {
    case cancelled
    case stateMismatch
    case malformedCallback
    case refused(String)
    case exchangeFailed
    case network

    var message: String? {
        switch self {
        case .cancelled:
            nil
        case .stateMismatch, .malformedCallback:
            "The instance answered with a link this iPhone did not ask for. Try again."
        case .refused:
            "The instance refused to link this iPhone."
        case .exchangeFailed:
            "The sign-in link expired or was already used. Try again."
        case .network:
            "Could not reach the instance. Check the address and your connection."
        }
    }
}
