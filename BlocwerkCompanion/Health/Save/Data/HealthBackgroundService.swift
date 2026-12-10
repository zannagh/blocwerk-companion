import Foundation

/// The service a background check uses. A launch by HealthKit shows no screen, so the key may not be loaded yet.
@MainActor
enum HealthBackgroundService {
    /// The signed-in account's service. With the Face ID lock armed, only while the app is unlocked: that key is read
    /// with the check that opens the app, never in the background.
    static func current(_ instances: InstanceStore, _ appLock: AppLock) async -> (any HealthService)? {
        guard DebugLaunch.authStub == nil else {
            return nil
        }
        if appLock.isArmed {
            return appLock.isLocked ? nil : APIHealthService.current(instances, instances.auth)
        }
        if !instances.auth.state.isSignedIn {
            await instances.start()
        }
        if case .signedIn(nil) = instances.auth.state {
            await instances.auth.refreshAccount()
        }
        return APIHealthService.current(instances, instances.auth)
    }
}
