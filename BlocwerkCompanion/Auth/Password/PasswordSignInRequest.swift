import Foundation

/// The body of `POST /api/device-link/password`. `totpCode` is sent once the instance asked for it.
struct PasswordSignInRequest: Encodable, Sendable {
    let login: String
    let password: String
    let totpCode: String?
    let device: String
}
