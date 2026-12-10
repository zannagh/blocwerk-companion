import Foundation

/// The account last seen signed in on each instance, so a background check needs no network to know whose memory to
/// use. Written whenever the app runs Health with the account known.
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

    static func account(on instance: URL, defaults: UserDefaults = .standard) -> UUID? {
        let known = defaults.dictionary(forKey: key) as? [String: String]
        return known?[instance.absoluteString].flatMap(UUID.init(uuidString:))
    }
}
