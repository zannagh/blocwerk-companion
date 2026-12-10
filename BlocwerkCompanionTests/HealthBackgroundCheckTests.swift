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

    @Test func switchedOff_answersAndChangesNothing() async throws {
        world.climb()

        #expect(await changed(check(service: world.service)) == 1)
        #expect(store.saves.isEmpty)
    }
}
