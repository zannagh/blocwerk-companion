import Foundation

/// What was last sent to each instance (token and key), so the token goes again only when one of them changed, or
/// after a week, and not on every launch; and which instances still have to hear that the token is gone (notifications
/// switched off here while one could not be reached). Kept in the app's defaults; forgotten with the key.
struct PushRegistrationMemory {
    static let resendAfter: TimeInterval = 7 * 24 * 60 * 60

    var defaults: UserDefaults = .standard

    func needsSend(instance: URL, token: String, keyTag: String, now: Date = .now) -> Bool {
        guard let stored = defaults.dictionary(forKey: Self.key(for: instance)),
              stored["token"] as? String == token,
              stored["keyTag"] as? String == keyTag,
              let sentAt = stored["sentAt"] as? Date
        else {
            return true
        }
        return now.timeIntervalSince(sentAt) >= Self.resendAfter
    }

    func remember(instance: URL, token: String, keyTag: String, now: Date = .now) {
        defaults.set(["token": token, "keyTag": keyTag, "sentAt": now], forKey: Self.key(for: instance))
    }

    func forget(instance: URL) {
        defaults.removeObject(forKey: Self.key(for: instance))
    }

    /// The token was sent to `instance` and not removed since.
    func wasSent(instance: URL) -> Bool {
        defaults.dictionary(forKey: Self.key(for: instance)) != nil
    }

    func hasPendingDelete(instance: URL) -> Bool {
        defaults.bool(forKey: Self.deleteKey(for: instance))
    }

    func setPendingDelete(_ pending: Bool, instance: URL) {
        if pending {
            defaults.set(true, forKey: Self.deleteKey(for: instance))
        } else {
            defaults.removeObject(forKey: Self.deleteKey(for: instance))
        }
    }

    private static func key(for instance: URL) -> String {
        "pushRegistration.\(KeychainCredentialStore.account(for: instance))"
    }

    private static func deleteKey(for instance: URL) -> String {
        "pushPendingDelete.\(KeychainCredentialStore.account(for: instance))"
    }
}
