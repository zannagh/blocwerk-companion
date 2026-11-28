import Foundation

/// Asks the person to prove it is them. The real one is Face ID; tests use a fake.
@MainActor
protocol BiometricAuthenticating: AnyObject {
    /// Whether the lock (Face ID or the passcode) can be used on this iPhone, with the reason when it cannot.
    func availability() -> BiometricAvailability

    /// Face ID, or the passcode when Face ID fails: the same check opens the lock and the key behind it.
    func authenticate(reason: String) async -> BiometricResult
}
