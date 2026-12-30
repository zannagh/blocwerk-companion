import Foundation
import Observation

/// The Blocwerk instances this app knows and the one that is active. A fresh install starts on the first preset
/// (blocwerk.app) without asking; another instance is added and chosen in Profile > App settings. A link switches only
/// to an instance already on the list. Signing in makes the active instance the user's choice (`isDefaultChoice`).
///
/// How to talk to the active instance: read `active` for its address, `pageURL(_:)` for a web
/// page on it, and `client` for an `APIClient` that signs with that instance's key (nil only
/// before an instance is chosen). `auth.state` says whether this iPhone is signed in there; a 401
/// through the client signs out by itself. Every instance keeps its own key in the Keychain, so
/// `activate(_:)` switches at once, without signing out of the one left behind.
@MainActor
@Observable
final class InstanceStore {
    static let presets = [
        URL(string: "https://blocwerk.app")!,
        URL(string: "https://experimental.blocwerk.app")!,
    ]

    private static let listKey = "instances"
    private static let activeKey = "activeInstance"
    private static let defaultChoiceKey = "activeInstanceIsDefault"
    /// The single address older builds stored.
    private static let legacyKey = "instanceURL"
    /// Everything the store keeps in the defaults (a debug fresh start removes them).
    static let storedKeys = [listKey, activeKey, defaultChoiceKey, legacyKey]

    /// The presets first, then the addresses added by hand.
    private(set) var instances: [URL]
    private(set) var active: URL?
    /// The active instance was set by the app on the first start, not chosen by the user.
    private(set) var isDefaultChoice: Bool
    let auth: AuthStore

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard, auth: AuthStore = AuthStore()) {
        self.defaults = defaults
        self.auth = auth
        let stored = (defaults.stringArray(forKey: Self.listKey) ?? []).compactMap(InstanceURL.parse)
        let legacy = defaults.string(forKey: Self.legacyKey).flatMap(InstanceURL.parse)
        instances = Self.merged(Self.presets + stored + [legacy].compactMap { $0 })
        let chosen = defaults.string(forKey: Self.activeKey).flatMap(InstanceURL.parse) ?? legacy
        active = chosen ?? Self.presets[0]
        isDefaultChoice = chosen == nil || defaults.bool(forKey: Self.defaultChoiceKey)
        if legacy != nil {
            defaults.removeObject(forKey: Self.legacyKey)
        }
        if legacy != nil || chosen == nil {
            save()
        }
        auth.onSignedIn = { [weak self] instance in
            self?.signedIn(on: instance)
        }
    }

    /// An `APIClient` for the active instance, signing with its key when there is one.
    var client: APIClient? {
        auth.client
    }

    /// A page of the active instance, for example `/walls`.
    func pageURL(_ path: String) -> URL? {
        // A `?query` in the path stays a query (appending it as a path would encode the question mark), and a `#card`
        // the place on the page.
        let parts = path.split(separator: "#", maxSplits: 1).map(String.init)
        guard let active, let page = parts.first else {
            return nil
        }
        let url = APIClient.url(for: page, on: active)
        guard parts.count == 2, var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url
        }
        components.fragment = parts[1]
        return components.url ?? url
    }

    func isPreset(_ instance: URL) -> Bool {
        Self.presets.contains(instance)
    }

    /// Reads the active instance's key. Call once at launch.
    func start() async {
        await auth.load(instance: active)
    }

    /// Adds a custom address (normalised, no duplicates) and makes it active. Nil when unusable.
    @discardableResult
    func add(_ text: String) async -> URL? {
        guard let url = InstanceURL.parse(text) else {
            return nil
        }
        instances = Self.merged(instances + [url])
        await activate(url)
        return url
    }

    /// Makes `instance` the active one and picks up its key.
    func activate(_ instance: URL) async {
        guard instances.contains(instance) else {
            return
        }
        if active != instance {
            isDefaultChoice = false
        }
        active = instance
        save()
        await auth.load(instance: instance)
    }

    /// Signed in on the active instance: it is the user's own choice now, so the self-hoster hint goes.
    func signedIn(on instance: URL) {
        guard isDefaultChoice, instance == active else {
            return
        }
        isDefaultChoice = false
        save()
    }

    /// Signs out of `instance` (revokes its key on the server if reachable, then forgets it here)
    /// and, unless it is a preset, takes it off the list. The first preset becomes active if it was.
    func remove(_ instance: URL) async {
        await auth.signOut(of: instance)
        if !isPreset(instance) {
            instances.removeAll { $0 == instance }
        }
        if active == instance, !isPreset(instance) {
            await activate(Self.presets[0])
        } else {
            save()
        }
    }

    private func save() {
        defaults.set(instances.filter { !isPreset($0) }.map(\.absoluteString), forKey: Self.listKey)
        defaults.set(active?.absoluteString, forKey: Self.activeKey)
        defaults.set(isDefaultChoice, forKey: Self.defaultChoiceKey)
    }

    private static func merged(_ urls: [URL]) -> [URL] {
        var seen = Set<String>()
        return urls.filter { seen.insert(KeychainCredentialStore.account(for: $0)).inserted }
    }
}
