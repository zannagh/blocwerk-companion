import Foundation

extension APIHealthService {
    /// The signed-in account's service; nil while signed out or before the instance has said who the key belongs to.
    @MainActor
    static func current(_ instances: InstanceStore, _ auth: AuthStore) -> APIHealthService? {
        guard case .signedIn(let account?) = auth.state, let client = instances.client else {
            return nil
        }
        return APIHealthService(client: client, accountId: account.id)
    }
}
