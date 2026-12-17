import Foundation

/// Why the store did not block or unblock.
enum ModerationStoreError: Error, Equatable {
    /// No account is open: signed out, or the key's account was never named.
    case noAccount
}
