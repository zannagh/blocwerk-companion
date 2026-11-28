import Foundation

/// Why Sign in with Apple, or linking an Apple ID, did not finish. `message` is what the screen shows; nil means the
/// person closed Apple's sheet and needs to hear nothing.
enum AppleSignInError: Error, Equatable {
    case cancelled
    /// Apple's sheet failed or gave no token.
    case authorizationFailed
    /// 404: no account is linked to this Apple ID; the instance's own sentence.
    case notLinked(String)
    /// 400 `invalid_grant`: Apple's token or the nonce was not accepted.
    case invalidGrant
    case rateLimited
    /// A refusal of the link route (400 or 409) with its sentence.
    case refused(String)
    case network
    case unexpected(Int)

    var message: String? {
        switch self {
        case .cancelled:
            nil
        case .authorizationFailed:
            "Sign in with Apple did not finish. Try again."
        case .notLinked(let message), .refused(let message):
            message
        case .invalidGrant:
            "Apple could not confirm this sign-in. Try again."
        case .rateLimited:
            "Too many attempts. Try again in a moment."
        case .network:
            "Could not reach the instance. Check the address and your connection."
        case .unexpected:
            "The instance could not use Sign in with Apple. Try again later."
        }
    }
}
