import Foundation
import Testing
@testable import Blocwerk

/// Signing out while the instance has not heard of a Health switch-off.
@MainActor
struct HealthSignOutTests {
    private static let account = UUID()
    private let memory = HealthMemory(
        directory: FileManager.default.temporaryDirectory.appending(path: "health-\(UUID().uuidString)", directoryHint: .isDirectory))

    @Test func theSwitchOffIsSentBeforeTheKeyGoes() async throws {
        let (auth, base, partition) = try await signedIn(healthStatus: 200)

        await auth.signOut()

        let sent = StubURLProtocol.recorded(for: base).map { "\($0.httpMethod ?? "") \($0.url?.path() ?? "")" }
        let optOut = try #require(sent.firstIndex(of: "PUT /api/v1/me/health"))
        let revoke = try #require(sent.firstIndex(of: "DELETE /api/v1/me/api-key"))
        #expect(optOut < revoke)
        #expect(memory.read(partition).pendingOff == nil)
    }

    @Test func unreachable_itIsReportedAndKept() async throws {
        let (auth, base, partition) = try await signedIn(healthStatus: 503)

        #expect(await auth.finishHealthSwitchOff(for: base) == false)
        await auth.signOut()

        #expect(auth.state == .signedOut)
        #expect(memory.read(partition).pendingOff == true)
    }

    @Test func signingOutAnyway_doesNotTryTheSwitchOffAgain() async throws {
        let (auth, base, partition) = try await signedIn(healthStatus: 503)
        #expect(await auth.finishHealthSwitchOff(for: base) == false)
        let tried = healthRequests(base)

        await auth.signOut()

        #expect(healthRequests(base) == tried)
        #expect(auth.state == .signedOut)
        #expect(memory.read(partition).pendingOff == true)
    }

    @Test func anotherAccountsSwitchOff_isNeitherSentNorAskedAbout() async throws {
        let (auth, base, partition) = try await signedIn(healthStatus: 200)
        // Signed in as B; what is pending belongs to A.
        try memory.update(partition) { $0.pendingOff = nil }
        let other = HealthMemory.partition(instance: base, account: UUID())
        try memory.update(other) { $0.pendingOff = true }

        #expect(await auth.finishHealthSwitchOff(for: base))
        await auth.signOut()

        #expect(healthRequests(base) == 0)
        #expect(memory.read(other).pendingOff == true)
    }

    @Test func removingAnInstanceThatIsNotActive_reportsAndKeepsTheSwitchOff() async throws {
        let (auth, base, partition) = try await signedIn(healthStatus: 503)
        await auth.load(instance: nil)
        let rest = HealthMemory.partition(instance: base, account: UUID())
        try memory.update(rest) { $0.isOn = true }

        // What the question before removing goes by.
        #expect(await auth.finishHealthSwitchOff(for: base) == false)
        await auth.signOut(of: base)

        #expect(await auth.credentials.loadKey(for: base) == nil)
        #expect(memory.read(partition).pendingOff == true)
        #expect(!memory.read(rest).isOn)
    }

    private func healthRequests(_ base: URL) -> Int {
        StubURLProtocol.recorded(for: base).count { $0.url?.path() == "/api/v1/me/health" }
    }

    @Test func nothingPending_asksNothing() async throws {
        let (auth, base, partition) = try await signedIn(healthStatus: 200)
        try memory.update(partition) { $0.pendingOff = nil }

        #expect(await auth.finishHealthSwitchOff(for: base))
        #expect(!StubURLProtocol.recorded(for: base).contains { $0.url?.path() == "/api/v1/me/health" })
    }

    private func signedIn(healthStatus: Int) async throws -> (AuthStore, URL, String) {
        let account = Self.account
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() {
            case "/api/v1/me/account":
                (200, Data(#"{"id":"\#(account.uuidString)","displayName":"A","keyName":"k"}"#.utf8))
            case "/api/v1/me/health":
                (healthStatus, Data(#"{"enabled":\#(request.httpMethod == "GET")}"#.utf8))
            default:
                (200, Data())
            }
        }
        let credentials = InMemoryCredentialStore()
        let auth = AuthStore(credentials: credentials, session: session)
        auth.healthMemory = memory
        auth.healthSync = HealthSync(source: FakeHealthWorkoutSource(), memory: memory)
        try credentials.save("bwk_one", for: base)
        await auth.load(instance: base)
        let partition = HealthMemory.partition(instance: base, account: account)
        try memory.update(partition) { $0.pendingOff = true }
        return (auth, base, partition)
    }
}
