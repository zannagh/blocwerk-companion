import Foundation

/// The body of `POST /api/device-link/password`. `totpCode` is sent once the instance asked for it:
/// the authenticator's six digits or a recovery code.
struct PasswordSignInRequest: Encodable, Sendable {
    let login: String
    let password: String
    let totpCode: String?
    let device: String
}
