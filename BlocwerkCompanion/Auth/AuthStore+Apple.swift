import Foundation

extension AuthStore {
    /// Sign in with Apple for the active instance: a nonce from the instance, Apple's sheet, then the instance trades the
    /// token for this iPhone's key. A refusal is shown on the sign-in card with the instance's own sentence ("not
    /// linked"). `automatic` is the run at launch when Face ID is on and the stored key is missing or rejected: closing
    /// Apple's sheet then says nothing.
    func signInWithApple(automatic: Bool = false) async {
        guard let instance, state == .signedOut || state == .confirming else {
            return
        }
        notice = nil
        pendingLink = nil
        state = .signingIn
        let anonymous = APIClient(baseURL: instance, session: session)
        do {
            let nonce = try await anonymous.appleNonce()
            let token = try await appleAuthorizer.identityToken(hashedNonce: AppleNonce.hashed(nonce))
            // Another instance became active meanwhile: its screen is not this sign-in's to change.
            guard self.instance == instance else {
                return
            }
            let issued = try await anonymous.appleSignIn(AppleSignInRequest(identityToken: token, nonce: nonce, device: DeviceName.current))
            guard self.instance == instance else {
                return
            }
            try credentials.save(issued.token, for: instance)
            key = issued.token
            state = .signedIn(nil)
            await refreshAccount()
        } catch let error as AppleSignInError {
            finishWithoutKey(error.message, on: instance)
        } catch {
            finishWithoutKey("The key could not be stored on this iPhone.", on: instance)
        }
    }

    /// With Face ID on, a missing or rejected key is replaced at once by Sign in with Apple, once per instance and
    /// launch; a failure leaves the ordinary sign-in card with its sentence.
    func signInWithAppleIfNeeded() async {
        guard automaticAppleSignIn, state == .signedOut, let instance, !automaticAttempts.contains(instance) else {
            return
        }
        automaticAttempts.insert(instance)
        await signInWithApple(automatic: true)
    }

    private func finishWithoutKey(_ message: String?, on instance: URL) {
        guard self.instance == instance else {
            return
        }
        state = .signedOut
        notice = message
    }
}
