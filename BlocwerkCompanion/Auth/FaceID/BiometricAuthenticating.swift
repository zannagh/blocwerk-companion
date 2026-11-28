import Foundation

/// Asks the person to prove it is them. The real one is Face ID; tests use a fake.
@MainActor
protocol BiometricAuthenticating: AnyObject {
    /// Whether Face ID can be used on this iPhone, with the reason when it cannot.
    func availability() -> BiometricAvailability

    /// `allowsPasscode`: the passcode is accepted when Face ID fails (the app lock); the key itself still needs Face ID.
    func authenticate(reason: String, allowsPasscode: Bool) async -> BiometricResult
}
