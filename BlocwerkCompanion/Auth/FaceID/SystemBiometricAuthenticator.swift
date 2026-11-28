import LocalAuthentication

/// Face ID through LocalAuthentication.
@MainActor
final class SystemBiometricAuthenticator: BiometricAuthenticating {
    func availability() -> BiometricAvailability {
        var error: NSError?
        if LAContext().canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            return .available
        }
        return .unavailable(Self.message(for: error))
    }

    func authenticate(reason: String, allowsPasscode: Bool) async -> BiometricResult {
        let context = LAContext()
        let policy: LAPolicy = allowsPasscode ? .deviceOwnerAuthentication : .deviceOwnerAuthenticationWithBiometrics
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
            "Set a passcode on this iPhone first: Face ID needs one."
        default:
            "Face ID is not available on this iPhone."
        }
    }
}
