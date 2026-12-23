import Foundation

/// Links the signed-in account to an Apple ID: a fresh nonce for every attempt (the instance spends it even when the
/// token is bad), Apple's sheet, then the link. The instance links only an account without an Apple ID, and only for a
/// key that was made in the last 15 minutes, so the refusal's sentence ("Sign in again on this iPhone to link") is shown
/// as it is.
@MainActor
enum AppleLinker {
    static func link(service: any ProfileService, authorizer: any AppleAuthorizing) async throws {
        let nonce = try await service.appleNonce()
        let apple = try await authorizer.authorize(hashedNonce: AppleNonce.hashed(nonce))
        try await service.linkApple(
            AppleLinkRequest(identityToken: apple.identityToken, nonce: nonce, authorizationCode: apple.authorizationCode))
    }
}
