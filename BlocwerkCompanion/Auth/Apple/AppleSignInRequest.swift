import Foundation

/// The body of `POST /api/device-link/apple`: what Apple signed, the nonce the instance issued, and the device's
/// name.
struct AppleSignInRequest: Encodable, Equatable, Sendable {
    let identityToken: String
    let nonce: String
    let device: String
    /// Left out when Apple sent none; an instance that does not know it ignores it.
    var authorizationCode: String?
}
