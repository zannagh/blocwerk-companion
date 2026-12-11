import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct InstanceStoreTests {
    private let defaults: UserDefaults
    private let credentials = InMemoryCredentialStore()

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "tests-\(UUID().uuidString)"))
    }

    private func makeStore(_ handler: @escaping StubURLProtocol.Handler = { _ in (404, Data()) })
        -> (InstanceStore, URL)
    {
        let (session, base) = StubURLProtocol.session(handler)
        let auth = AuthStore(credentials: credentials, authenticator: FakeWebAuthenticator.approving(code: "x"), session: session)
        return (InstanceStore(defaults: defaults, auth: auth), base)
    }

    @Test func listsThePresetsAndMigratesTheOldAddress() {
        defaults.set("https://climb.example", forKey: "instanceURL")
        let (store, _) = makeStore()

        #expect(store.instances.map(\.absoluteString)
            == ["https://blocwerk.app", "https://experimental.blocwerk.app", "https://climb.example"])
        #expect(store.active?.absoluteString == "https://climb.example")
        #expect(defaults.string(forKey: "instanceURL") == nil)
        #expect(InstanceStore(defaults: defaults).active?.absoluteString == "https://climb.example")
    }

    @Test func addsNormalisedAddressesOnce() async {
        let (store, _) = makeStore()

        #expect(await store.add("  Climb.example/ ")?.absoluteString == "https://climb.example")
        #expect(await store.add("https://climb.example") != nil)
        #expect(await store.add("blocwerk.app") != nil)
        #expect(await store.add("http://climb.example") == nil)

        #expect(store.instances.count == 3)
        #expect(store.active?.absoluteString == "https://blocwerk.app")
        #expect(store.pageURL("/walls")?.absoluteString == "https://blocwerk.app/walls")
        #expect(InstanceStore(defaults: defaults).instances.count == 3)
    }

    @Test func aFreshInstallStartsOnBlocwerkAppWithoutAsking() async {
        let (store, _) = makeStore()
        #expect(store.active == InstanceStore.presets[0])
        #expect(store.active?.absoluteString == "https://blocwerk.app")
        #expect(store.isDefaultChoice)
        #expect(defaults.string(forKey: "activeInstance") == "https://blocwerk.app")
        #expect(InstanceStore(defaults: defaults).isDefaultChoice)

        // Choosing it again keeps it a default; choosing another is the user's choice from then on.
        await store.activate(InstanceStore.presets[0])
        #expect(store.isDefaultChoice)
        await store.activate(InstanceStore.presets[1])
        #expect(!store.isDefaultChoice)
        #expect(!InstanceStore(defaults: defaults).isDefaultChoice)
        #expect(InstanceStore(defaults: defaults).active == InstanceStore.presets[1])
    }

    @Test func signingInEndsTheDefaultChoice() async {
        let (store, _) = makeStore()
        #expect(store.isDefaultChoice)
        store.signedIn(on: InstanceStore.presets[1])
        #expect(store.isDefaultChoice, "a sign-in elsewhere ended the default")

        store.auth.useStub(.signedOut, instance: store.active)
        store.auth.prepareSignIn()
        await store.auth.signIn()
        #expect(store.auth.state.isSignedIn)
        #expect(!store.isDefaultChoice)
        #expect(!InstanceStore(defaults: defaults).isDefaultChoice)
        #expect(InstanceStore(defaults: defaults).active == InstanceStore.presets[0])
    }

    @Test func aKeyReadAtLaunchEndsTheDefaultChoice() async throws {
        try credentials.save("bwk_app", for: InstanceStore.presets[0])
        let (store, _) = makeStore()
        #expect(store.isDefaultChoice)
        await store.start()
        #expect(store.auth.state.isSignedIn)
        #expect(!store.isDefaultChoice)
    }

    @Test func anInstanceChosenBeforeIsNoDefault() {
        defaults.set("https://climb.example", forKey: "activeInstance")
        let (store, _) = makeStore()
        #expect(store.active?.absoluteString == "https://climb.example")
        #expect(!store.isDefaultChoice)
    }

    @Test func activatingSwitchesToThatInstancesKey() async throws {
        let (store, base) = makeStore()
        let preset = InstanceStore.presets[0]
        try credentials.save("bwk_preset", for: preset)
        try credentials.save("bwk_custom", for: base)

        await store.add(base.absoluteString)
        #expect(store.auth.key == "bwk_custom")
        #expect(store.auth.state.isSignedIn)

        await store.activate(preset)
        #expect(store.auth.key == "bwk_preset")
        #expect(store.client?.baseURL == preset)

        await store.activate(URL(string: "https://unknown.example")!)
        #expect(store.active == preset)
    }

    @Test func removingSignsOutOfThatInstance() async throws {
        let (store, base) = makeStore { _ in (204, Data()) }
        try credentials.save("bwk_custom", for: base)
        await store.add(base.absoluteString)

        await store.remove(base)

        let revoke = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(revoke.httpMethod == "DELETE")
        #expect(revoke.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_custom")
        #expect(try credentials.key(for: base) == nil)
        #expect(!store.instances.contains(base))
        #expect(store.active == InstanceStore.presets[0])
    }

    @Test func removingAnInactiveInstanceRevokesItsOwnKey() async throws {
        let (store, base) = makeStore { _ in (204, Data()) }
        try credentials.save("bwk_custom", for: base)
        try credentials.save("bwk_preset", for: InstanceStore.presets[0])
        await store.add(base.absoluteString)
        await store.activate(InstanceStore.presets[0])

        await store.remove(base)

        let revoke = try #require(StubURLProtocol.recorded(for: base).last)
        #expect(revoke.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_custom")
        #expect(try credentials.key(for: base) == nil)
        #expect(try credentials.key(for: InstanceStore.presets[0]) == "bwk_preset")
        #expect(store.auth.key == "bwk_preset")
    }
}
