import Foundation

extension AuthStore {
    /// Sign in with Apple for the active instance: a nonce from the instance, Apple's sheet, then the instance trades the
    /// token for this iPhone's key. A refusal is shown on the sign-in card with the instance's own sentence ("not
    /// linked"). Closing Apple's sheet says nothing. Answers why it did not sign in, nil when it did.
    @discardableResult
    func signInWithApple() async -> AppleSignInError? {
        guard let instance, state == .signedOut || state == .confirming else {
            return nil
        }
        notice = nil
        pendingLink = nil
        state = .signingIn
        let anonymous = APIClient(baseURL: instance, session: session)
        do {
            let nonce = try await anonymous.appleNonce()
            let apple = try await appleAuthorizer.authorize(hashedNonce: AppleNonce.hashed(nonce))
            // Another instance became active meanwhile: its screen is not this sign-in's to change.
            guard self.instance == instance else {
                return nil
            }
            let issued = try await anonymous.appleSignIn(AppleSignInRequest(
                identityToken: apple.identityToken, nonce: nonce, device: DeviceName.current, authorizationCode: apple.authorizationCode))
            guard self.instance == instance else {
                return nil
            }
            try credentials.save(issued.token, for: instance)
            forgetBackgroundAccount(on: instance)
            key = issued.token
            state = .signedIn(nil)
            await refreshAccount()
            return nil
        } catch let error as AppleSignInError {
            finishWithoutKey(error.message, on: instance)
            return error
        } catch {
            finishWithoutKey("The key could not be stored on this device.", on: instance)
            return .unexpected(0)
        }
    }

    /// With Face ID on, a missing or rejected key is replaced at once by Sign in with Apple, once per instance and
    /// launch; a failure leaves the ordinary sign-in card with its sentence.
    func signInWithAppleIfNeeded() async {
        guard automaticAppleSignIn, state == .signedOut, let instance, !automaticAttempts.contains(instance) else {
            return
        }
        automaticAttempts.insert(instance)
        await signInWithApple()
    }

    private func finishWithoutKey(_ message: String?, on instance: URL) {
        guard self.instance == instance else {
            return
        }
        state = .signedOut
        notice = message
    }
}
