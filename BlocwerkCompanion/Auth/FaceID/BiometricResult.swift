import LocalAuthentication

/// How a Face ID (or passcode) check ended.
enum BiometricResult {
    /// The context that passed: the Keychain reads the key with it, so the person is asked once.
    case success(LAContext?)
    /// Not passed, with the sentence to show.
    case failure(String)
}
