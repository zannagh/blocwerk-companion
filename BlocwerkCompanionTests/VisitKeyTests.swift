import Foundation
import Testing
@testable import Blocwerk

/// A key store whose reads fail, as the Keychain does before Face ID or the device unlock.
final class LockedCredentialStore: CredentialStore {
    func key(for instance: URL) throws -> String? {
        throw CredentialStoreError(status: -25308)
    }

    func save(_ key: String, for instance: URL) throws {}

    func delete(for instance: URL) throws {}
}

@MainActor
struct VisitKeyTests {
    private let a = URL(string: "https://a.blocwerk.test")!
    private let b = URL(string: "https://b.blocwerk.test")!
    private let token = "AbCdEfGhIjKlMnOpQrStUvWxYz0123456789-_abcde"

    /// The account read after a load gets no answer: no network in these tests.
    private static func offline() -> URLSession {
        StubURLProtocol.session { _ in (404, Data()) }.0
    }

    @Test func theKeyIsTheStoredOneForTheLinksInstanceNeverTheOneInMemory() async throws {
        let credentials = InMemoryCredentialStore()
        try credentials.save("bwk_a", for: a)
        try credentials.save("bwk_b", for: b)
        let auth = AuthStore(credentials: credentials, session: Self.offline())
        await auth.load(instance: a)
        // A is in memory; B's link reads B's stored key, also while A's key is the one in use.
        #expect(try await auth.storedKey(for: b) == "bwk_b")
        #expect(try await auth.storedKey(for: a) == "bwk_a")
        try credentials.delete(for: b)
        #expect(try await auth.storedKey(for: b) == nil)
    }

    @Test func aFailedKeyReadIsNotTheGuestFlow() async {
        let auth = AuthStore(credentials: LockedCredentialStore(), session: Self.offline())
        let (session, base) = StubURLProtocol.session { _ in (200, Data()) }
        let link = VisitLink(token: token, origin: base, instance: base)
        let api = VisitAPI(origin: base, authorizer: VisitAPI.forLink(link) { try await auth.storedKey(for: $0) }.authorizer, session: session)
        let model = VisitModel(link: link, api: api)
        await model.load()
        #expect(model.phase == .failed("This device's key for this instance could not be read yet. Try again once the device is unlocked."))
        #expect(StubURLProtocol.recorded(for: base).isEmpty, "no request goes out as a guest")
    }

    @Test func aRefusedKeySaysSoAndSignsNothingOut() async throws {
        let credentials = InMemoryCredentialStore()
        try credentials.save("bwk_a", for: a)
        let auth = AuthStore(credentials: credentials, session: Self.offline())
        await auth.load(instance: a)
        let (session, base) = StubURLProtocol.session { _ in (401, Data()) }
        try credentials.save("bwk_old", for: base)
        let link = VisitLink(token: token, origin: base, instance: base)
        let api = VisitAPI(origin: base, authorizer: VisitAPI.forLink(link) { try await auth.storedKey(for: $0) }.authorizer, session: session)
        let model = VisitModel(link: link, api: api)
        await model.load()
        #expect(model.phase == .failed("This device's sign-in for this instance no longer works. Sign in there again, then open the link."))
        #expect(auth.state.isSignedIn)
        #expect(try credentials.key(for: base) == "bwk_old")
    }
}
