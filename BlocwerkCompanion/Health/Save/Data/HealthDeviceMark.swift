import Foundation
import Security

/// This iPhone's mark on the workouts it writes. Kept in the Keychain on this device only: it outlives a reinstall
/// (the app's files do not) and never moves to another device, by a backup or iCloud. A device takes back only workouts
/// with its own mark, so it never removes another device's. The item has no access control: reading it never asks.
enum HealthDeviceMark {
    private static let service = "app.blocwerk.companion.health-device"

    /// nil while the Keychain cannot be read (before the first unlock): workouts are then written unmarked and none is
    /// taken back.
    static func current() -> String? {
        if let found = read() {
            return found
        }
        let mark = UUID().uuidString.lowercased()
        let item: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "device",
            kSecValueData as String: Data(mark.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        switch SecItemAdd(item as CFDictionary, nil) {
        case errSecSuccess: return mark
        case errSecDuplicateItem: return read()
        default: return nil
        }
    }

    private static func read() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: "device",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var result: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }
}
