import Foundation

/// The body of `POST /api/v1/me/apple`: links the Apple ID to the signed-in account.
struct AppleLinkRequest: Encodable, Equatable, Sendable {
    let identityToken: String
    let nonce: String
    /// Left out when Apple sent none; an instance that does not know it ignores it.
    var authorizationCode: String?
}
