import Foundation

/// The account last seen signed in on each instance, so a background check needs no network to know whose memory to
/// use. Written whenever the app runs Health with the account known; forgotten whenever the key there goes or changes,
/// or the instance names another account, so a check never uses one account's memory with another account's key.
enum HealthBackgroundAccount {
    private static let key = "healthBackgroundAccounts"

    static func remember(_ account: UUID, on instance: URL, defaults: UserDefaults = .standard) {
        var known = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        guard known[instance.absoluteString] != account.uuidString else {
            return
        }
        known[instance.absoluteString] = account.uuidString
        defaults.set(known, forKey: key)
    }

    /// After a sign-out or a new key: until the app has run Health with the account again, the background check skips.
    static func forget(on instance: URL, defaults: UserDefaults = .standard) {
        guard var known = defaults.dictionary(forKey: key) as? [String: String],
              known.removeValue(forKey: instance.absoluteString) != nil
        else {
            return
        }
        defaults.set(known, forKey: key)
    }

    static func account(on instance: URL, defaults: UserDefaults = .standard) -> UUID? {
        let known = defaults.dictionary(forKey: key) as? [String: String]
        return known?[instance.absoluteString].flatMap(UUID.init(uuidString:))
    }
}
