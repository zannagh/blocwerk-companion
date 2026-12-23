import AuthenticationServices
import UIKit

/// Apple's sheet: asks for an identity token for the hashed nonce (no name or email: the instance only needs to know
/// which Apple ID signed).
@MainActor
final class SystemAppleAuthorizer: NSObject, AppleAuthorizing, ASAuthorizationControllerDelegate,
    ASAuthorizationControllerPresentationContextProviding
{
    private var continuation: CheckedContinuation<AppleAuthorization, any Error>?
    private var controller: ASAuthorizationController?

    /// One sheet at a time: a second request while Apple's sheet is open is refused (its nonce is spent by the caller).
    func authorize(hashedNonce: String) async throws -> AppleAuthorization {
        guard continuation == nil else {
            throw AppleSignInError.authorizationFailed
        }
        let request = ASAuthorizationAppleIDProvider().createRequest()
        request.requestedScopes = []
        request.nonce = hashedNonce
        return try await withCheckedThrowingContinuation { continuation in
            self.continuation = continuation
            let controller = ASAuthorizationController(authorizationRequests: [request])
            controller.delegate = self
            controller.presentationContextProvider = self
            self.controller = controller
            controller.performRequests()
        }
    }

    nonisolated func authorizationController(controller: ASAuthorizationController, didCompleteWithAuthorization authorization: ASAuthorization) {
        let credential = authorization.credential as? ASAuthorizationAppleIDCredential
        let answer = AppleAuthorization(identityToken: credential?.identityToken, authorizationCode: credential?.authorizationCode)
        Task { @MainActor in
            finish(answer.map(Result.success) ?? .failure(AppleSignInError.authorizationFailed))
        }
    }

    nonisolated func authorizationController(controller: ASAuthorizationController, didCompleteWithError error: any Error) {
        let canceled = (error as? ASAuthorizationError)?.code == .canceled
        Task { @MainActor in
            finish(.failure(canceled ? AppleSignInError.cancelled : AppleSignInError.authorizationFailed))
        }
    }

    nonisolated func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        MainActor.assumeIsolated {
            let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            return scenes.flatMap(\.windows).first(where: \.isKeyWindow) ?? ASPresentationAnchor()
        }
    }

    private func finish(_ result: Result<AppleAuthorization, any Error>) {
        controller = nil
        let waiting = continuation
        continuation = nil
        waiting?.resume(with: result)
    }
}
