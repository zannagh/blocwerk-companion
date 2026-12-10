import Foundation

/// What was last sent to each instance (token and key), so the token goes again only when one of them changed, or
/// after a week, and not on every launch. Kept in the app's defaults; forgotten with the key.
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

    private static func key(for instance: URL) -> String {
        "pushRegistration.\(KeychainCredentialStore.account(for: instance))"
    }
}
