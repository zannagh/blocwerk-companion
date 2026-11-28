import Foundation
import LocalAuthentication
import Security

/// Keeps API keys in the Keychain as generic passwords, one item per instance address. Items never leave this
/// device (no backup, no iCloud Keychain). They are readable after the first unlock, or, with Face ID on, only to a
/// Face ID check of the current set of faces (a new face invalidates the key; the instance then signs in again).
struct KeychainCredentialStore: CredentialStore {
    var service = "app.blocwerk.companion.api-key"
    /// Whether a key saved now goes behind Face ID; asked at every save.
    var protectsWithFaceID: @Sendable () -> Bool = { UserDefaults.standard.bool(forKey: AppSettings.faceIDKey) }
    var biometricContext = BiometricContext.shared

    func key(for instance: URL) throws -> String? {
        var query = baseQuery(for: instance)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        // A key behind Face ID is read with the context that already passed it; otherwise the system asks.
        let context = biometricContext.current ?? LAContext()
        context.localizedReason = "Open your Blocwerk key"
        query[kSecUseAuthenticationContext as String] = context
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
        let item = try Self.newItem(for: instance, key: key, behindFaceID: protectsWithFaceID(), service: service)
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

    /// The attributes of a new item: readable after the first unlock, or behind Face ID (`.biometryCurrentSet`, on an
    /// iPhone with a passcode, this device only).
    static func newItem(for instance: URL, key: String, behindFaceID: Bool, service: String) throws -> [String: Any] {
        var item: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account(for: instance),
            kSecValueData as String: Data(key.utf8),
        ]
        if behindFaceID {
            guard let access = SecAccessControlCreateWithFlags(
                nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .biometryCurrentSet, nil)
            else {
                throw CredentialStoreError(status: errSecParam)
            }
            item[kSecAttrAccessControl as String] = access
        } else {
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        }
        return item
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
