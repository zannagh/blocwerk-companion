import Foundation
import Observation

/// Turns Face ID on or off: checks Face ID can be used, asks once, then moves the keys of every instance behind Face ID
/// (or back) and arms (or disarms) the lock. The setting only changes once the keys have moved.
@MainActor
@Observable
final class FaceIDSwitch {
    private(set) var isWorking = false
    /// Why the last change did not happen.
    private(set) var message: String?

    private let settings: AppSettings
    private let credentials: any CredentialStore
    private let lock: AppLock
    private let authenticator: any BiometricAuthenticating
    private let instances: () -> [URL]

    init(
        settings: AppSettings, credentials: any CredentialStore, lock: AppLock, authenticator: any BiometricAuthenticating,
        instances: @escaping () -> [URL]
    ) {
        self.settings = settings
        self.credentials = credentials
        self.lock = lock
        self.authenticator = authenticator
        self.instances = instances
    }

    func setEnabled(_ on: Bool) async {
        guard !isWorking, on != settings.usesFaceID else {
            return
        }
        isWorking = true
        message = nil
        defer { isWorking = false }
        if on {
            await enable()
        } else {
            await disable()
        }
    }

    private func enable() async {
        if case .unavailable(let reason) = authenticator.availability() {
            message = reason
            return
        }
        switch await authenticator.authenticate(reason: "Turn on Face ID for Blocwerk", allowsPasscode: false) {
        case .failure(let reason):
            message = reason
        case .success(let context):
            settings.setUsesFaceID(true)
            do {
                try moveKeys()
            } catch {
                settings.setUsesFaceID(false)
                try? moveKeys()
                message = "The keys could not be moved behind Face ID. Face ID stays off."
                return
            }
            BiometricContext.shared.current = context
            lock.arm()
        }
    }

    private func disable() async {
        switch await authenticator.authenticate(reason: "Turn off Face ID for Blocwerk", allowsPasscode: false) {
        case .failure(let reason):
            message = reason
        case .success(let context):
            // The keys are behind Face ID: read them with the check that just passed.
            BiometricContext.shared.current = context
            settings.setUsesFaceID(false)
            do {
                try moveKeys()
            } catch {
                settings.setUsesFaceID(true)
                message = "The keys could not be moved out from behind Face ID. Face ID stays on."
                return
            }
            lock.disarm()
        }
    }

    private func moveKeys() throws {
        for instance in instances() {
            try credentials.reprotect(for: instance)
        }
    }
}
