import Foundation
import Testing
@testable import Blocwerk

/// What is written, and that nothing is written twice.
struct HealthSaveWriteTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    @Test func switchedOff_nothingHappens() async throws {
        world.climb()
        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty && store.accessRequests == 0)
    }

    @Test func anAppOnlySession_isWrittenOnceWithTimesAndEffort() async throws {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(effort: 7))

        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves == [HealthWorkoutDraft(
            sync: HealthSyncID(instance: "here", activity: climb.id), version: 1, start: climb.start, end: climb.end,
            device: world.device)])
        #expect(store.own.map(\.effort) == [7])
        #expect(try world.status(of: climb.id) == .saved)
    }

    @Test func runsAtTheSameTime_writeOnce() async throws {
        try world.switchOn()
        world.climb()
        let (saver, service) = (world.saver, world.service)

        async let first = saver.run(service)
        async let second = saver.run(service)
        async let third = saver.run(service)
        _ = try await (first, second, third)

        #expect(store.saves.count == 1)
    }

    @Test func tooFresh_saysWhenToLookAgain() async throws {
        try world.switchOn()
        world.climb(HealthSaveWorld.session(to: 5))

        #expect(try await world.saver.run(world.service) == HealthTestData.ago(-10))
        #expect(store.saves.isEmpty)
    }

    @Test(arguments: [(130.0, 20.0), (60.0, 50.0), (41.0, 10.0), (200.0, 99.0)])
    func anyOverlappingWorkout_preventsIt(from: Double, to: Double) async throws {
        try world.switchOn()
        world.climb()
        world.watch(from: from, to: to)

        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty)
    }

    @Test func aWorkoutThatOnlyTouches_doesNot() async throws {
        try world.switchOn()
        world.climb()
        world.watch(from: 40, to: 10)

        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
    }

    @Test func sessionsFromBeforeTheDayOfSwitchingOn_stayOut() async throws {
        world.service.list = [HealthSaveWorld.session(from: 2_000, to: 1_900), HealthSaveWorld.session(from: 500, to: 400)]
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        // Now is 8:00, so today began 480 minutes ago.
        try await world.saver.switchOn(world.service, calendar: calendar)
        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty && store.accessRequests == 1)

        world.climb(HealthSaveWorld.session(from: 470, to: 400))
        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
    }

    @Test func withoutProofThatReadingWorks_nothingIsAdded_untilConfirmed() async throws {
        try world.switchOn()
        world.climb()
        store.readingRefused = true

        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty)
        #expect(try await world.saver.status(world.service) == .seesNoOthers)

        try await world.saver.confirmNoOtherWorkouts(world.service)
        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
        #expect(try await world.saver.status(world.service) == .on)
    }

    @Test func writingNotAllowed_nothingHappens_andNothingCountsAsDeleted() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        store.maySave = false
        let written = store.own
        store.own = []

        try await world.saver.run(world.service)
        #expect(try world.status(of: climb.id) == .saved)
        #expect(try await world.saver.status(world.service) == .notAllowed)

        store.maySave = true
        store.own = written
        try await world.saver.run(world.service)
        #expect(store.saves.count == 1)
    }

    @Test func effortNotAllowed_theWorkoutIsStillWritten() async throws {
        try world.switchOn()
        world.climb(HealthSaveWorld.session(effort: 5))
        store.maySaveEffort = false

        try await world.saver.run(world.service)
        #expect(store.own.count == 1 && store.efforts.isEmpty)
    }

    @Test func theSameTimeOnAnotherInstance_isNotWrittenTwice() async throws {
        try world.switchOn()
        let climb = world.climb()
        store.own = [HealthOwnWorkout(
            id: UUID(), sync: HealthSyncID(instance: "there", activity: UUID()), version: 1, start: climb.start, end: climb.end)]

        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty && store.own.count == 1)
    }

    @Test func anUnreadableMemory_stopsEverything() async throws {
        try world.switchOn()
        world.climb()
        try Data("x".utf8).write(to: world.memory.directory.appending(path: "test.json"))

        await #expect(throws: (any Error).self) { try await world.saver.run(world.service) }
        #expect(throws: (any Error).self) { try world.memory.update("test") { $0.isOn = true } }
        #expect(store.saves.isEmpty)
    }
}
