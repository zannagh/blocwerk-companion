import Foundation

extension AuthStore {
    /// First step of signing in: makes the link and shows its match code. The browser sheet
    /// covers the app, so the code has to be seen before it opens.
    func prepareSignIn(signup: Bool = false) {
        guard let instance, state == .signedOut else {
            return
        }
        notice = nil
        pendingLink = DeviceLink(instance: instance, device: DeviceName.current, signup: signup)
        state = .confirming
    }

    func cancelSignIn() {
        guard state == .confirming else {
            return
        }
        pendingLink = nil
        state = .signedOut
    }

    /// Runs the prepared device link: consent page in the browser, then the code for a key.
    func signIn() async {
        guard state == .confirming, let link = pendingLink, !finishesStubSignIn() else {
            return
        }
        let instance = link.instance
        state = .signingIn
        defer {
            if self.instance == instance {
                pendingLink = nil
            }
        }
        do {
            let callback = try await authenticator.authenticate(link.pageURL, callbackScheme: DeviceLink.callbackScheme)
            // Another instance became active meanwhile: its screen is not this sign-in's to change.
            guard self.instance == instance else {
                return
            }
            let code = try link.code(from: callback)
            let issued = try await exchange(code: code, link: link)
            guard self.instance == instance else {
                return
            }
            try credentials.save(issued.token, for: instance)
            forgetBackgroundAccount(on: instance)
            key = issued.token
            state = .signedIn(nil)
            offersAppleLink = true
            await refreshAccount()
        } catch let error as DeviceLinkError {
            guard self.instance == instance else {
                return
            }
            state = .signedOut
            notice = error.message
        } catch {
            guard self.instance == instance else {
                return
            }
            state = .signedOut
            notice = "The key could not be stored on this device."
        }
    }

    /// Revokes the key on the instance when it can be reached, and always forgets it here.
    func signOut() async {
        // Now: a 401 on the way out forgets the key, and with it whose writes and photos these are.
        let leaving = leavingReader
        if let instance, let client, key != nil {
            await removePushToken(client, instance)
            await revoke(client, of: instance)
        }
        if let instance {
            try? credentials.delete(for: instance)
            forgetBackgroundAccount(on: instance)
            WallCaches.clear(for: instance, signingOut: leaving)
            onSignedOut(leaving, instance)
            healthMemory.forget(instance: instance)
            scanFirstMemory.forget(instance: instance, account: readerId)
            filterMemory.forget(leaving.marks.accountId)
        }
        key = nil
        state = .signedOut
        notice = nil
    }

    /// Not for an instance that has just failed to answer ("Sign out anyway"): sign-out would wait for it again, and the
    /// revoked key stops its pushes anyway.
    private func removePushToken(_ client: APIClient, _ instance: URL) async {
        if !healthSendFailed.contains(instance) {
            await beforeSignOut(client, instance)
        }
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
        guard let storedKey = await credentials.loadKey(for: other) else {
            return
        }
        let client = APIClient(baseURL: other, authorizer: BearerAuthorizer(key: storedKey), session: session)
        await removePushToken(client, other)
        await revoke(client, of: other)
        try? credentials.delete(for: other)
        forgetBackgroundAccount(on: other)
        let leaving = LeavingReader(key: storedKey)
        WallCaches.clear(for: other, signingOut: leaving)
        onSignedOut(leaving, other)
        healthMemory.forget(instance: other)
        // Who was signed in there is not known here: every wall waiting on that instance goes.
        scanFirstMemory.forget(instance: other, account: nil)
        filterMemory.forget(nil, staying: readerId)
    }
}
