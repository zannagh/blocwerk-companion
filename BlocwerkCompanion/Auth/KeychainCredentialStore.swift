import Foundation
import Security

/// Keeps API keys in the Keychain as generic passwords, one item per instance address. Items are
/// readable after the first unlock and never leave this device (no backup, no iCloud Keychain).
struct KeychainCredentialStore: CredentialStore {
    var service = "app.blocwerk.companion.api-key"

    func key(for instance: URL) throws -> String? {
        var query = baseQuery(for: instance)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess, let data = result as? Data else {
            throw CredentialStoreError(status: status)
        }
        return String(data: data, encoding: .utf8)
    }

    func save(_ key: String, for instance: URL) throws {
        try delete(for: instance)
        var item = baseQuery(for: instance)
        item[kSecValueData as String] = Data(key.utf8)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw CredentialStoreError(status: status)
        }
    }

    func delete(for instance: URL) throws {
        let status = SecItemDelete(baseQuery(for: instance) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw CredentialStoreError(status: status)
        }
    }

    private func baseQuery(for instance: URL) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: Self.account(for: instance),
        ]
    }

    /// The item's account: the normalised instance address, so `https://x/` and `https://x` match.
    static func account(for instance: URL) -> String {
        var text = instance.absoluteString.lowercased()
        while text.hasSuffix("/") {
            text.removeLast()
        }
        return text
    }
}
