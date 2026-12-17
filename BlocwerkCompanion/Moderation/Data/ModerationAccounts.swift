import Foundation

/// Which account a stored key belongs to, remembered once the instance named it, so the block list and the reported
/// items apply from launch and offline, before the instance answers again. Keyed by the instance and a tag of the key:
/// another sign-in always has another key.
enum ModerationAccounts {
    private static let key = "moderationAccounts"

    static func remember(_ account: UUID, instance: URL, keyTag: String, defaults: UserDefaults = .standard) {
        var known = defaults.dictionary(forKey: key) as? [String: String] ?? [:]
        let slot = slot(instance, keyTag)
        guard known[slot] != account.uuidString else {
            return
        }
        known[slot] = account.uuidString
        defaults.set(known, forKey: key)
    }

    static func account(instance: URL, keyTag: String, defaults: UserDefaults = .standard) -> UUID? {
        let known = defaults.dictionary(forKey: key) as? [String: String]
        return known?[slot(instance, keyTag)].flatMap(UUID.init(uuidString:))
    }

    /// Remembers the account the instance named for the current key (the runner calls it on every change), so the
    /// next launch knows the reader before the instance answers.
    @MainActor
    static func rememberNamed(auth: AuthStore, instance: URL?, defaults: UserDefaults = .standard) {
        guard case .signedIn(let account?) = auth.state, let instance else {
            return
        }
        remember(account.id, instance: instance, keyTag: auth.panelPhotoOwner.keyTag, defaults: defaults)
    }

    /// The signed-in reader: the account the instance named, else the one remembered for this key; nil signed out or
    /// before this key's account was ever known.
    @MainActor
    static func reader(auth: AuthStore, instance: URL?, defaults: UserDefaults = .standard) -> UUID? {
        guard case .signedIn(let account) = auth.state else {
            return nil
        }
        if let account {
            return account.id
        }
        guard let instance else {
            return nil
        }
        return Self.account(instance: instance, keyTag: auth.panelPhotoOwner.keyTag, defaults: defaults)
    }

    private static func slot(_ instance: URL, _ keyTag: String) -> String {
        "\(instance.absoluteString)#\(keyTag)"
    }
}
