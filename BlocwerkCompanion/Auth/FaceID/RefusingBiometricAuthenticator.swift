import Foundation

/// Debug screenshots (`-bwLockScreen YES`): Face ID that never passes.
@MainActor
final class RefusingBiometricAuthenticator: BiometricAuthenticating {
    func availability() -> BiometricAvailability {
        .available
    }

    func authenticate(reason: String) async -> BiometricResult {
        .failure("You were not recognised. Try again.")
    }
}
