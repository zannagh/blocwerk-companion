import Foundation
import Observation

/// Turns the lock on or off: checks it can be used, asks once, then moves the keys of every instance behind it (or back)
/// and arms (or disarms) the lock. All or nothing: when one key cannot move, the ones already moved go back and the
/// setting stays as it was.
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
        switch await authenticator.authenticate(reason: "Turn on the lock for Blocwerk") {
        case .failure(let reason):
            message = reason
        case .success(let context):
            // The keys move with the check that just passed (they are read, then saved behind the lock).
            BiometricContext.shared.current = context
            guard move(to: true) else {
                BiometricContext.shared.clear()
                message = "The keys could not be moved behind the lock. The lock stays off."
                return
            }
            lock.arm()
        }
    }

    private func disable() async {
        switch await authenticator.authenticate(reason: "Turn off the lock for Blocwerk") {
        case .failure(let reason):
            message = reason
        case .success(let context):
            // The keys are behind the lock: read them with the check that just passed.
            BiometricContext.shared.current = context
            guard move(to: false) else {
                message = "The keys could not be moved out from behind the lock. The lock stays on."
                return
            }
            lock.disarm()
        }
    }

    /// Saves every key again under the new setting. On a failure the setting goes back and the keys already saved
    /// are saved again under it, so no instance is left on the other side.
    private func move(to on: Bool) -> Bool {
        let previous = settings.usesFaceID
        settings.setUsesFaceID(on)
        var moved: [URL] = []
        for instance in instances() {
            do {
                try credentials.reprotect(for: instance)
                moved.append(instance)
            } catch {
                settings.setUsesFaceID(previous)
                for done in moved {
                    try? credentials.reprotect(for: done)
                }
                return false
            }
        }
        return true
    }
}
