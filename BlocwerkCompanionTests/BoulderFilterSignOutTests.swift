import Foundation
import Testing
@testable import Blocwerk

/// The boulder lists' filters leave this iPhone with their account: a sign-out, or a key that stopped working, which is
/// also how the app hears of a deleted account.
@MainActor
struct BoulderFilterSignOutTests {
    private let memory = BoulderFilterMemory(defaults: UserDefaults(suiteName: "BoulderFilterSignOutTests-\(UUID().uuidString)")!)
    private let first = UUID()
    private let second = UUID()
    private let walls = [UUID(), UUID()]

    @Test func signingOutForgetsTheAccountsFiltersOnEveryWallAndNobodyElses() async throws {
        let auth = try await signedIn(as: first)
        rememberBoth()

        await auth.signOut()

        #expect(!remembers(first) && remembers(second))
    }

    @Test func aKeyThatStoppedWorkingForgetsTheAccountsFilters() async throws {
        let auth = try await signedIn(as: first)
        rememberBoth()

        auth.keyStoppedWorking("bwk_one")

        #expect(!remembers(first) && remembers(second))
    }

    @Test func anAccountDeletedWhileTheAppWasClosedLeavesNoFilters() async throws {
        rememberBoth()

        // The first answer after the start is a 401: whose key it was is not known.
        let auth = try await signedIn(as: nil)

        #expect(auth.state == .signedOut)
        #expect(!remembers(first) && !remembers(second))
        #expect(memory.defaults.data(forKey: BoulderFilterMemory.key) == nil)
    }

    @Test func signingOutOfAnotherInstanceKeepsWhoIsStillSignedIn() async throws {
        let auth = try await signedIn(as: first)
        let other = try #require(URL(string: "https://other.invalid"))
        try auth.credentials.save("bwk_two", for: other)
        rememberBoth()

        await auth.signOut(of: other)

        #expect(remembers(first) && !remembers(second))
    }

    private func rememberBoth() {
        var chosen = BoulderFilter()
        chosen.favourites = true
        for wall in walls {
            memory.remember(chosen, wall: wall, user: first)
            memory.remember(chosen, wall: wall, user: second)
        }
    }

    /// On every wall; false when on none. Anything between fails.
    private func remembers(_ account: UUID) -> Bool {
        let found = walls.filter { wall in
            var restored = BoulderFilter()
            memory.restore(into: &restored, wall: wall, user: account)
            return restored.favourites
        }
        #expect(found.isEmpty || found == walls)
        return !found.isEmpty
    }

    /// `account` nil: the instance refuses the key.
    private func signedIn(as account: UUID?) async throws -> AuthStore {
        let (session, base) = StubURLProtocol.session { request in
            guard request.url?.path() == "/api/v1/me/account" else {
                return (200, Data())
            }
            guard let account else {
                return (401, Data())
            }
            return (200, Data(#"{"id":"\#(account.uuidString)","displayName":"A","keyName":"k"}"#.utf8))
        }
        let credentials = InMemoryCredentialStore()
        let auth = AuthStore(credentials: credentials, session: session)
        auth.filterMemory = memory
        auth.scanFirstMemory = .isolated()
        auth.healthMemory = HealthMemory(
            directory: FileManager.default.temporaryDirectory.appending(path: "health-\(UUID().uuidString)", directoryHint: .isDirectory))
        auth.backgroundAccounts = UserDefaults(suiteName: "background-\(UUID().uuidString)")!
        try credentials.save("bwk_one", for: base)
        await auth.load(instance: base)
        return auth
    }
}
