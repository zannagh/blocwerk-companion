import Foundation
import LocalAuthentication
import Security

/// Keeps API keys in the Keychain as generic passwords, one item per instance address. Items never leave this
/// device (no backup, no iCloud Keychain). They are readable after the first unlock, or, with the lock on, only to a
/// Face ID or passcode check (the one that opens the app lock also opens the key).
struct KeychainCredentialStore: CredentialStore {
    var service = "app.blocwerk.companion.api-key"
    /// Whether a key saved now goes behind Face ID; asked at every save.
    var protectsWithFaceID: @Sendable () -> Bool = { UserDefaults.standard.bool(forKey: AppSettings.faceIDKey) }
    var biometricContext = BiometricContext.shared

    func key(for instance: URL) throws -> String? {
        var query = baseQuery(for: instance)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        query[kSecUseAuthenticationContext as String] = readingContext()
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

    /// Whether an item exists. Attributes only, so a key behind the lock is neither read nor asked for.
    func hasKey(for instance: URL) -> Bool {
        var query = baseQuery(for: instance)
        query[kSecReturnAttributes as String] = true
        query[kSecUseAuthenticationContext as String] = Self.silentContext()
        let status = SecItemCopyMatching(query as CFDictionary, nil)
        return status == errSecSuccess || status == errSecInteractionNotAllowed
    }

    /// The context that opened the lock reads a protected key without a second question. Without one a read never asks
    /// (it would block the caller): the key then counts as missing and the instance signs in again.
    private func readingContext() -> LAContext {
        biometricContext.current ?? Self.silentContext()
    }

    private static func silentContext() -> LAContext {
        let context = LAContext()
        context.interactionNotAllowed = true
        return context
    }

    func save(_ key: String, for instance: URL) throws {
        let item = try Self.newItem(for: instance, key: key, behindFaceID: protectsWithFaceID(), service: service)
        // Add first: an item is replaced only once the new one is stored, so a failed write never loses the key.
        let status = SecItemAdd(item as CFDictionary, nil)
        switch status {
        case errSecSuccess:
            return
        case errSecDuplicateItem:
            try replace(item, for: instance)
        default:
            throw CredentialStoreError(status: status)
        }
    }

    func delete(for instance: URL) throws {
        let status = SecItemDelete(baseQuery(for: instance) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw CredentialStoreError(status: status)
        }
    }

    /// The attributes of a new item: readable after the first unlock, or behind the lock (`.userPresence`: Face ID or
    /// the passcode, on an iPhone with a passcode, this device only).
    static func newItem(for instance: URL, key: String, behindFaceID: Bool, service: String) throws -> [String: Any] {
        var item: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account(for: instance),
            kSecValueData as String: Data(key.utf8),
        ]
        if behindFaceID {
            guard let access = SecAccessControlCreateWithFlags(
                nil, kSecAttrAccessibleWhenPasscodeSetThisDeviceOnly, .userPresence, nil)
            else {
                throw CredentialStoreError(status: errSecParam)
            }
            item[kSecAttrAccessControl as String] = access
        } else {
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        }
        return item
    }

    func baseQuery(for instance: URL) -> [String: Any] {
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
