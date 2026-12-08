import Foundation

extension AuthStore {
    /// Sends a Health switch-off that `instance` has not heard of, with its key. false when the signed-in account of
    /// it still has one to send.
    @discardableResult
    func finishHealthSwitchOff(for instance: URL) async -> Bool {
        guard healthSync.memory.hasPendingOff(instance: instance) else {
            return true
        }
        let stored = instance == self.instance ? key : await credentials.loadKey(for: instance)
        guard let stored else {
            return false
        }
        let client = APIClient(baseURL: instance, authorizer: BearerAuthorizer(key: stored), session: session)
        guard let account = try? await client.account() else {
            return false
        }
        let service = APIHealthService(client: client, accountId: account.id)
        try? await healthSync.finishSwitchOff(service)
        return healthSync.memory.read(service.partition).pendingOff != true
    }
}
