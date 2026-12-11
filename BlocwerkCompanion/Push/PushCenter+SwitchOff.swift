import Foundation

extension PushCenter {
    /// Turned off here: the token is removed from every instance it was sent to, not only the active one. Each stays
    /// pending until its instance confirms.
    func switchOff(instances: [URL], auth: AuthStore) async {
        for instance in instances where memory.wasSent(instance: instance) {
            memory.forget(instance: instance)
            memory.setPendingDelete(true, instance: instance)
        }
        await sendPendingDeletes(instances: instances, auth: auth)
    }

    /// Sends the removals still pending (at the switch-off, then on each return to the app while off here). Signed out
    /// of an instance, or its key refused, its removal is done: a revoked key's pushes end with it.
    func sendPendingDeletes(instances: [URL], auth: AuthStore) async {
        guard isOffOnThisDevice else {
            return
        }
        for instance in instances where memory.hasPendingDelete(instance: instance) {
            guard auth.credentials.hasKey(for: instance) else {
                memory.setPendingDelete(false, instance: instance)
                continue
            }
            // A key behind Face ID that cannot be read yet: tried again next time.
            guard let key = await auth.credentials.loadKey(for: instance) else {
                continue
            }
            let client = APIClient(baseURL: instance, authorizer: BearerAuthorizer(key: key), session: auth.session)
            do {
                try await client.unregisterPushToken()
                memory.setPendingDelete(false, instance: instance)
            } catch APIError.unauthorized {
                memory.setPendingDelete(false, instance: instance)
            } catch {
                // Offline or refused: tried again on the next return to the app.
            }
        }
    }
}
