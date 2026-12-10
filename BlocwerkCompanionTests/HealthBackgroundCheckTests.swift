import Foundation
import os
import Testing
@testable import Blocwerk

/// A change of workouts in Health, reported while the app may be closed.
struct HealthBackgroundCheckTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func check(service: (any HealthService)?) -> HealthBackgroundCheck {
        HealthBackgroundCheck(saver: world.saver) { service }
    }

    /// Runs `changed` and says how often `done` was called.
    private func changed(_ check: HealthBackgroundCheck, error: (any Error)? = nil) async -> Int {
        let calls = OSAllocatedUnfairLock(initialState: 0)
        await check.changed(error: error) { calls.withLock { $0 += 1 } }
        return calls.withLock { $0 }
    }

    @Test func aWatchWorkoutArrivingLater_removesOurs() async throws {
        try world.switchOn()
        world.climb()
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        world.watch(from: 110, to: 30)

        #expect(await changed(check(service: world.service)) == 1)
        #expect(store.own.isEmpty)
    }

    @Test func aFailedRun_stillAnswers() async throws {
        try world.switchOn()
        world.climb()
        store.isLocked = true

        #expect(await changed(check(service: world.service)) == 1)
        #expect(store.saves.isEmpty)
    }

    @Test func withoutAnAccount_answersAndChangesNothing() async throws {
        try world.switchOn()
        world.climb()

        #expect(await changed(check(service: nil)) == 1)
        #expect(store.saves.isEmpty)
    }

    @Test func anErrorFromHealth_answersWithoutARun() async throws {
        try world.switchOn()
        world.climb()

        #expect(await changed(check(service: world.service), error: CocoaError(.fileReadNoPermission)) == 1)
        #expect(store.saves.isEmpty)
    }

    @Test func aSlowCheck_answersAtTheDeadline_andOnlyOnce() async throws {
        try world.switchOn()
        let gate = AsyncGate()
        let check = HealthBackgroundCheck(
            saver: world.saver,
            service: {
                await gate.wait()
                return nil
            },
            deadline: .milliseconds(20))
        let (answers, answered) = AsyncStream<Void>.makeStream()
        let calls = OSAllocatedUnfairLock(initialState: 0)
        let running = Task {
            await check.changed(error: nil) {
                calls.withLock { $0 += 1 }
                answered.yield()
            }
        }

        for await _ in answers {
            break
        }
        #expect(calls.withLock { $0 } == 1)
        gate.release()
        await running.value
        #expect(calls.withLock { $0 } == 1)
    }

    /// Writing and edits wait for the app to open.
    @Test func onlyRemoves_neverWrites() async throws {
        try world.switchOn()
        world.climb()

        #expect(await changed(check(service: world.service)) == 1)
        #expect(store.saves.isEmpty)
    }

    /// An older session's duplicate is left for the app to find when it opens.
    @Test func looksOnlyAtTheLastTwoDays() async throws {
        try world.memory.update(world.service.partition) {
            $0.isOn = true
            $0.since = HealthTestData.ago(10_000)
        }
        world.climb(HealthSaveWorld.session(from: 5_000, to: 4_940))
        try await world.saver.run(world.service)
        #expect(store.own.count == 1)
        world.watch(from: 4_990, to: 4_950)

        #expect(await changed(check(service: world.service)) == 1)
        #expect(store.own.count == 1)
        try await world.saver.run(world.service)
        #expect(store.own.isEmpty)
    }

    @Test func theCompletion_runsOnce() {
        let calls = OSAllocatedUnfairLock(initialState: 0)
        let once = HealthOnceCall { calls.withLock { $0 += 1 } }
        once.call()
        once.call()
        #expect(calls.withLock { $0 } == 1)
    }

    @Test func theAccount_isRememberedPerInstance() throws {
        let defaults = try #require(UserDefaults(suiteName: "health-background-\(UUID().uuidString)"))
        let here = URL(string: "https://wall.example")!
        let account = UUID()
        #expect(HealthBackgroundAccount.account(on: here, defaults: defaults) == nil)
        HealthBackgroundAccount.remember(account, on: here, defaults: defaults)
        #expect(HealthBackgroundAccount.account(on: here, defaults: defaults) == account)
        #expect(HealthBackgroundAccount.account(on: URL(string: "https://other.example")!, defaults: defaults) == nil)
    }

    @Test func switchedOff_answersAndChangesNothing() async throws {
        world.climb()

        #expect(await changed(check(service: world.service)) == 1)
        #expect(store.saves.isEmpty)
    }
}
