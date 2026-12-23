import Foundation

/// Why signing in with a username and password did not finish. `message` is the sentence the sign-in sheet shows;
/// `totpRequired` is no failure but the step to the code, and `instanceChanged` needs no words.
enum PasswordSignInError: Error, Equatable {
    /// 400 `invalid_grant`: an unknown login, a wrong password or a locked account, which the instance does not tell apart.
    case invalidGrant
    /// 400 `totp_required`: the password is right, and the account has two-factor on.
    case totpRequired
    /// 400 `invalid_totp`: a wrong code, or one already used.
    case invalidTotp
    /// 400 `last_recovery_code` with the instance's sentence: right, but it signs in only on the web, where two-factor
    /// goes off in the same step. It was not used up.
    case lastRecoveryCode(String?)
    /// 400 `invalid_request`: a field is missing.
    case invalidRequest
    case rateLimited
    /// 404: the instance turned this sign-in off.
    case turnedOff
    /// 403 with the instance's sentence (a kiosk tablet).
    case refused(String)
    case network
    case keyNotStored
    /// Another instance became active, or the app is already signed in.
    case instanceChanged
    case unexpected(Int)

    var message: String? {
        switch self {
        case .invalidGrant:
            "The username or password is not right. After 5 wrong tries, signing in is paused for 15 minutes."
        case .totpRequired, .instanceChanged:
            nil
        case .invalidTotp:
            "That code did not work. Enter the code your authenticator app shows now."
        case .lastRecoveryCode(let message):
            message ?? "This is your last recovery code. Sign in with the browser to use it: there you can switch two-factor off as well, so you don't lock yourself out."
        case .invalidRequest:
            "Enter your username or e-mail and your password."
        case .rateLimited:
            "Too many attempts. Wait a few minutes, then try again."
        case .turnedOff:
            "This instance does not offer signing in with a username. Use Sign in or Sign in with Apple."
        case .refused(let message):
            message
        case .network:
            "Could not reach the instance. Check the address and your connection."
        case .keyNotStored:
            "The key could not be stored on this device."
        case .unexpected:
            "The instance could not sign you in. Try again later."
        }
    }
}
