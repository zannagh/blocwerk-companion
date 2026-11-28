import Foundation

extension DebugLaunch {
    /// The lock: armed when the setting is on. `-bwLockScreen YES` opens locked with a refusing stand-in for Face ID, for
    /// screenshots.
    @MainActor
    static func makeAppLock() -> AppLock {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "bwLockScreen") {
            return AppLock(armed: true, authenticator: RefusingBiometricAuthenticator())
        }
        #endif
        return AppLock(armed: UserDefaults.standard.bool(forKey: AppSettings.faceIDKey), authenticator: SystemBiometricAuthenticator())
    }
}
