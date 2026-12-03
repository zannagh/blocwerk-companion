import Foundation
import Testing
@testable import Blocwerk

/// What Health remembers belongs to one account and goes when its key does.
@MainActor
struct HealthAccountTests {
    private let memory = HealthMemory(
        directory: FileManager.default.temporaryDirectory.appending(path: "health-\(UUID().uuidString)", directoryHint: .isDirectory))
    private let instance = URL(string: "https://wall.example")!

    @Test func anotherAccountOnTheSameInstance_startsOff() throws {
        let first = HealthMemory.partition(instance: instance, account: UUID())
        try memory.update(first) { $0.isOn = true }

        #expect(memory.read(first).isOn)
        #expect(!memory.read(HealthMemory.partition(instance: instance, account: UUID())).isOn)
    }

    @Test func forgettingAnInstance_leavesTheOthers() throws {
        let here = HealthMemory.partition(instance: instance, account: UUID())
        let elsewhere = HealthMemory.partition(instance: URL(string: "https://other.example")!, account: UUID())
        try memory.update(here) { $0.isOn = true }
        try memory.update(elsewhere) { $0.isOn = true }

        memory.forget(instance: instance)

        #expect(!memory.read(here).isOn)
        #expect(memory.read(elsewhere).isOn)
    }

    @Test func signingOut_andARevokedKey_forget() async throws {
        let (session, base) = StubURLProtocol.session { _ in (200, Data()) }
        let credentials = InMemoryCredentialStore()
        let auth = AuthStore(credentials: credentials, session: session)
        auth.healthMemory = memory
        let partition = HealthMemory.partition(instance: base, account: UUID())
        let remember = { try memory.update(partition) { $0.isOn = true } }

        try credentials.save("bwk_one", for: base)
        await auth.load(instance: base)
        try remember()
        await auth.signOut()
        #expect(!memory.read(partition).isOn)

        try credentials.save("bwk_two", for: base)
        await auth.load(instance: nil)
        try remember()
        await auth.signOut(of: base)
        #expect(!memory.read(partition).isOn)

        try credentials.save("bwk_three", for: base)
        await auth.load(instance: base)
        try remember()
        auth.keyStoppedWorking("bwk_three")
        #expect(!memory.read(partition).isOn)
    }
}
