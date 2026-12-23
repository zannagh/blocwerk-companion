import Foundation

/// What Apple's sheet gives for one request.
struct AppleAuthorization: Equatable, Sendable {
    /// The identity token (a JWT): which Apple ID signed.
    let identityToken: String
    /// With this one-time code the instance can withdraw the sign-in at Apple once the Apple ID is unlinked or the
    /// account is gone. Signing in works without it.
    let authorizationCode: String?
}

extension AppleAuthorization {
    /// From the credential's data; nil without a readable token.
    init?(identityToken: Data?, authorizationCode: Data?) {
        guard let token = identityToken.flatMap({ String(data: $0, encoding: .utf8) }) else {
            return nil
        }
        self.init(identityToken: token, authorizationCode: authorizationCode.flatMap { String(data: $0, encoding: .utf8) })
    }
}
