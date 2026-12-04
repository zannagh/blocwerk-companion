import CryptoKit
import Foundation

/// Who photos belong to: the account once the instance has named it, and a tag of this iPhone's key, which is also
/// known offline. Another sign-in always has another key.
struct PanelPhotoOwner: Codable, Hashable, Sendable {
    var accountId: UUID?
    var keyTag: String

    init(accountId: UUID? = nil, keyTag: String) {
        self.accountId = accountId
        self.keyTag = keyTag
    }

    /// The tag only tells keys apart; the key cannot be worked out from it.
    init(accountId: UUID?, key: String?) {
        let digest = SHA256.hash(data: Data("panel-photos:\(key ?? "")".utf8))
        self.init(accountId: accountId, keyTag: digest.prefix(8).map { String(format: "%02x", $0) }.joined())
    }

    /// Whose photos with this owner are, for `reader`.
    func access(for reader: PanelPhotoOwner) -> PanelPhotoAccess {
        if let accountId, let own = reader.accountId {
            return accountId == own ? .mine : .someoneElses
        }
        if keyTag == reader.keyTag {
            return .mine
        }
        return reader.accountId == nil ? .unknown : .someoneElses
    }
}
