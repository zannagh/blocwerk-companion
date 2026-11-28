import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct CredentialStoreTests {
    private let first = URL(string: "https://one.example")!
    private let second = URL(string: "https://two.example")!

    @Test func keepsOneKeyPerInstance() throws {
        let store = InMemoryCredentialStore()
        try store.save("bwk_one", for: first)
        try store.save("bwk_two", for: second)
        try store.save("bwk_one_again", for: URL(string: "https://ONE.example/")!)

        #expect(try store.key(for: first) == "bwk_one_again")
        #expect(try store.key(for: second) == "bwk_two")
        try store.delete(for: first)
        #expect(try store.key(for: first) == nil)
        #expect(try store.key(for: second) == "bwk_two")
    }

    @Test func keychainAccountIsTheNormalisedAddress() {
        #expect(KeychainCredentialStore.account(for: URL(string: "https://Climb.Example/wall/")!)
            == "https://climb.example/wall")
    }

    @Test func loadingPicksTheKeyOfTheChosenInstance() async throws {
        let store = InMemoryCredentialStore()
        try store.save("bwk_two", for: second)
        // A stubbed session: the account lookup gets a 404 instead of going to the network.
        let (session, _) = StubURLProtocol.session { _ in (404, Data()) }
        let auth = AuthStore(
            credentials: store, authenticator: FakeWebAuthenticator.approving(code: "x"), session: session)

        await auth.load(instance: first)
        #expect(auth.state == .signedOut)

        await auth.load(instance: second)
        #expect(auth.state.isSignedIn)
        #expect(auth.key == "bwk_two")
    }
}
