import Foundation

/// The service a background check uses. A launch by HealthKit shows no screen, so the key may not be loaded yet.
@MainActor
enum HealthBackgroundService {
    /// The signed-in account's service. With the Face ID lock armed, only while the app is unlocked: that key is read
    /// with the check that opens the app, never in the background. Otherwise the stored key is read without asking
    /// the instance anything and without Sign in with Apple, and the account is the one last seen on the instance.
    static func current(_ instances: InstanceStore, _ appLock: AppLock) async -> (any HealthService)? {
        guard DebugLaunch.authStub == nil else {
            return nil
        }
        if appLock.isArmed {
            return appLock.isLocked ? nil : APIHealthService.current(instances, instances.auth)
        }
        if !instances.auth.state.isSignedIn {
            await instances.auth.loadKey(instance: instances.active)
        }
        if let known = APIHealthService.current(instances, instances.auth) {
            return known
        }
        guard instances.auth.state.isSignedIn, let client = instances.client,
              let account = HealthBackgroundAccount.account(on: client.baseURL, defaults: instances.auth.backgroundAccounts)
        else {
            return nil
        }
        return APIHealthService(client: client, accountId: account)
    }
}
