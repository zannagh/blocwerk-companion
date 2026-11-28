import Foundation

extension AuthStore {
    /// Runs the device link: consent page in the browser, then the code for a key.
    func signIn() async {
        guard let instance, state == .signedOut else {
            return
        }
        notice = nil
        state = .signingIn
        let link = DeviceLink(instance: instance, device: DeviceName.current)
        do {
            let callback = try await authenticator.authenticate(link.pageURL, callbackScheme: DeviceLink.callbackScheme)
            let code = try link.code(from: callback)
            let issued = try await exchange(code: code, link: link)
            try credentials.save(issued.token, for: instance)
            key = issued.token
            state = .signedIn(nil)
            await refreshAccount()
        } catch let error as DeviceLinkError {
            state = .signedOut
            notice = error.message
        } catch {
            state = .signedOut
            notice = "The key could not be stored on this iPhone."
        }
    }

    /// Revokes the key on the instance when it can be reached, and always forgets it here.
    func signOut() async {
        if let client, key != nil {
            try? await client.revokeOwnKey()
        }
        if let instance {
            try? credentials.delete(for: instance)
        }
        key = nil
        state = .signedOut
        notice = nil
    }

    private func exchange(code: String, link: DeviceLink) async throws(DeviceLinkError) -> IssuedKey {
        guard let client else {
            throw .network
        }
        do {
            return try await client.exchange(code: code, link: link)
        } catch is APIError {
            throw .exchangeFailed
        } catch {
            throw .network
        }
    }
}

extension AuthStore {
    /// Signs out of any instance, active or not: revokes its stored key when the instance can be
    /// reached, and always deletes it here.
    func signOut(of other: URL) async {
        if other == instance {
            await signOut()
            return
        }
        guard let storedKey = try? credentials.key(for: other) else {
            return
        }
        let client = APIClient(baseURL: other, authorizer: BearerAuthorizer(key: storedKey), session: session)
        try? await client.revokeOwnKey()
        try? credentials.delete(for: other)
    }
}
