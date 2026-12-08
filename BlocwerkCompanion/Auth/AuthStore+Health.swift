import Foundation

extension AuthStore {
    /// Sends a Health switch-off that `instance` has not heard of, for the account signed in there. false when that
    /// account still has one to send. Another account's stays until it signs in again.
    @discardableResult
    func finishHealthSwitchOff(for instance: URL) async -> Bool {
        healthSendFailed.remove(instance)
        var known: UUID?
        if instance == self.instance, case .signedIn(let account?) = state {
            known = account.id
        }
        guard hasPendingHealthSwitchOff(instance, account: known) else {
            return true
        }
        let sent = await sendHealthSwitchOff(to: instance, account: known)
        if !sent {
            healthSendFailed.insert(instance)
        }
        return sent
    }

    /// With the account not known (not read yet, or an instance that is not active), any account's counts until the
    /// instance says who the key belongs to.
    private func hasPendingHealthSwitchOff(_ instance: URL, account: UUID?) -> Bool {
        guard let account else {
            return healthSync.memory.hasPendingOff(instance: instance)
        }
        return healthSync.memory.read(HealthMemory.partition(instance: instance, account: account)).pendingOff == true
    }

    private func sendHealthSwitchOff(to instance: URL, account known: UUID?) async -> Bool {
        let stored = instance == self.instance ? key : await credentials.loadKey(for: instance)
        guard let stored else {
            return false
        }
        let client = APIClient(baseURL: instance, authorizer: BearerAuthorizer(key: stored), session: session)
        var account = known
        if account == nil {
            account = try? await client.account().id
        }
        guard let account else {
            return false
        }
        let service = APIHealthService(client: client, accountId: account)
        try? await healthSync.finishSwitchOff(service)
        return healthSync.memory.read(service.partition).pendingOff != true
    }

    /// Sends a pending switch-off while the key still works, then revokes it. When the instance has just failed to
    /// answer ("Sign out anyway"), neither is waited for: the switch-off is kept, the revoke runs on its own.
    func revoke(_ client: APIClient, of instance: URL) async {
        if healthSendFailed.remove(instance) != nil {
            Task { try? await client.revokeOwnKey() }
            return
        }
        await finishHealthSwitchOff(for: instance)
        healthSendFailed.remove(instance)
        try? await client.revokeOwnKey()
    }
}
