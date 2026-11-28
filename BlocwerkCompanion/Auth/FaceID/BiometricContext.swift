import Foundation
import LocalAuthentication

/// The context that last passed Face ID. The Keychain reads a Face ID-protected key with it, so one check at launch
/// covers both the lock screen and the key. Cleared when the app locks.
final class BiometricContext: @unchecked Sendable {
    static let shared = BiometricContext()

    private let lock = NSLock()
    private var stored: LAContext?

    var current: LAContext? {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }

    func clear() {
        lock.withLock {
            stored?.invalidate()
            stored = nil
        }
    }
}
