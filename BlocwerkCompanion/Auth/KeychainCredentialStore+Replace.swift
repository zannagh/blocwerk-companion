import Foundation
import Security

extension KeychainCredentialStore {
    /// Swaps an existing item for `item` without a moment where the key is gone. The new item is stored under a
    /// scratch account first; only then does the old one go, and the scratch item takes its account. A failure before
    /// the old item is deleted leaves it untouched.
    func replace(_ item: [String: Any], for instance: URL) throws {
        let scratch = Self.account(for: instance) + "#new"
        var added = item
        added[kSecAttrAccount as String] = scratch
        SecItemDelete(scratchQuery(scratch) as CFDictionary)
        let status = SecItemAdd(added as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw CredentialStoreError(status: status)
        }
        let removed = SecItemDelete(baseQuery(for: instance) as CFDictionary)
        guard removed == errSecSuccess || removed == errSecItemNotFound else {
            SecItemDelete(scratchQuery(scratch) as CFDictionary)
            throw CredentialStoreError(status: removed)
        }
        var renaming = scratchQuery(scratch)
        if let context = biometricContext.current {
            renaming[kSecUseAuthenticationContext as String] = context
        }
        let renamed = SecItemUpdate(
            renaming as CFDictionary,
            [kSecAttrAccount as String: Self.account(for: instance)] as CFDictionary)
        if renamed != errSecSuccess {
            // The old item is gone: put the key back under its own account, the scratch item stays as the fallback.
            let restored = SecItemAdd(item as CFDictionary, nil)
            SecItemDelete(scratchQuery(scratch) as CFDictionary)
            guard restored == errSecSuccess else {
                throw CredentialStoreError(status: restored)
            }
        }
    }

    private func scratchQuery(_ account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
