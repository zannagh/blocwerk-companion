import CryptoKit
import Foundation

/// Who this iPhone sends for: the account, once the instance has named it, and a fingerprint of this iPhone's key, which
/// is known without a signal too. Another sign-in always has another key.
struct MarkReader: Hashable, Sendable {
    var accountId: UUID?
    var keyTag: String?

    /// The start of a SHA-256 hash: it tells keys apart, and the key cannot be worked out from it.
    static func tag(of key: String) -> String {
        SHA256.hash(data: Data("mark-queue:\(key)".utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    /// Somebody is signed in.
    var isKnown: Bool {
        accountId != nil || keyTag != nil
    }

    /// Whether `item` is surely this reader's: what they see and send, and what their sign-out deletes.
    func owns(_ item: some OwnedByReader) -> Bool {
        isKnown && ownership(of: item) == .mine
    }

    /// Whose `item` is, for this reader.
    func ownership(of item: some OwnedByReader) -> MarkOwnership {
        // A key never passes to another person, but after an account merge it answers with another account. It also
        // proves it while the instance has not said who is signed in.
        if let tag = item.ownerTag, tag == keyTag {
            return .mine
        }
        if let owner = item.ownerId {
            return owner == accountId ? .mine : .someoneElses
        }
        return item.ownerTag == keyTag ? .mine : .unclear
    }
}
