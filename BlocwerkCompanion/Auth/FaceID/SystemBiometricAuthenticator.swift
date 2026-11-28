import LocalAuthentication

/// Face ID through LocalAuthentication.
@MainActor
final class SystemBiometricAuthenticator: BiometricAuthenticating {
    func availability() -> BiometricAvailability {
        var error: NSError?
        if LAContext().canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) {
            return .available
        }
        return .unavailable(Self.message(for: error))
    }

    func authenticate(reason: String) async -> BiometricResult {
        let context = LAContext()
        // The key behind the lock is read with this context: one check opens both, and stays valid for the lock's timeout.
        context.touchIDAuthenticationAllowableReuseDuration = AppLock.timeout
        let policy = LAPolicy.deviceOwnerAuthentication
        var error: NSError?
        guard context.canEvaluatePolicy(policy, error: &error) else {
            return .failure(Self.message(for: error))
        }
        do {
            try await context.evaluatePolicy(policy, localizedReason: reason)
            return .success(context)
        } catch {
            return .failure(Self.message(for: error as NSError))
        }
    }

    static func message(for error: NSError?) -> String {
        switch LAError.Code(rawValue: error?.code ?? 0) {
        case .biometryNotEnrolled:
            "Face ID is not set up on this iPhone. Set it up in Settings > Face ID & Passcode."
        case .biometryLockout:
            "Face ID is locked. Unlock the iPhone with its passcode first."
        case .userCancel, .appCancel, .systemCancel:
            "Face ID was cancelled."
        case .authenticationFailed:
            "Face ID did not recognise you. Try again."
        case .passcodeNotSet:
            "Set a passcode on this iPhone first: the lock needs one."
        default:
            "Face ID and the passcode are not available on this iPhone."
        }
    }
}
