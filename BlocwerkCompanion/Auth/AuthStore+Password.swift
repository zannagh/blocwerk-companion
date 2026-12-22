import Foundation

extension AuthStore {
    /// Signs in to the active instance with a username (or e-mail) and password, and the code once the instance asked
    /// for one (`PasswordSignInError.totpRequired`). The key is fresh, so the app offers to link an Apple ID right after,
    /// as after the web sign-in. A failure leaves the state signed out and throws the reason for the sheet to show.
    func signInWithPassword(login: String, password: String, totpCode: String?) async throws(PasswordSignInError) {
        guard let instance, state == .signedOut else {
            throw .instanceChanged
        }
        notice = nil
        pendingLink = nil
        let anonymous = APIClient(baseURL: instance, session: session)
        let request = PasswordSignInRequest(login: login, password: password, totpCode: totpCode, device: DeviceName.current)
        let issued = try await anonymous.passwordSignIn(request)
        // Another instance became active meanwhile, or another sign-in finished: this key is not that screen's.
        guard self.instance == instance, state == .signedOut else {
            throw .instanceChanged
        }
        do {
            try credentials.save(issued.token, for: instance)
            forgetBackgroundAccount(on: instance)
        } catch {
            throw .keyNotStored
        }
        MarkQueues.nameOldWrites(on: instance, keyTag: nil)
        key = issued.token
        state = .signedIn(nil)
        offersAppleLink = true
        await refreshAccount()
    }
}
