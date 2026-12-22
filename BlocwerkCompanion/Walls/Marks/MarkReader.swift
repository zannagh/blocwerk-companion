import CryptoKit
import Foundation

/// Who the queue sends for: the account, once the instance has named it, and a fingerprint of this iPhone's key, which
/// is known without a signal too. Another sign-in always has another key.
struct MarkReader: Hashable, Sendable {
    var accountId: UUID?
    var keyTag: String?

    /// The start of a SHA-256 hash: it tells keys apart, and the key cannot be worked out from it.
    static func tag(of key: String) -> String {
        SHA256.hash(data: Data("mark-queue:\(key)".utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// Whose write `mark` is, for this reader.
    func ownership(of mark: QueuedMark) -> MarkOwnership {
        if let owner = mark.ownerId {
            if let accountId {
                return owner == accountId ? .mine : .someoneElses
            }
            // Signed in, but the instance has not said as whom: only the same key proves it.
            return mark.ownerTag != nil && mark.ownerTag == keyTag ? .mine : .someoneElses
        }
        return mark.ownerTag == keyTag ? .mine : .unclear
    }
}
