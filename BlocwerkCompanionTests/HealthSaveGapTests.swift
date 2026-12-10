import Foundation
import Testing
@testable import Blocwerk

/// What the review's code changes slipped through, and only the phone that ended a session writing it.
struct HealthSaveGapTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    @Test func runsAreKeptApart() async throws {
        let counter = Overlaps()
        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<5 {
                group.addTask {
                    try await world.saver.alone {
                        await counter.enter()
                        try await Task.sleep(for: .milliseconds(5))
                        await counter.leave()
                    }
                }
            }
            try await group.waitForAll()
        }
        #expect(await counter.most == 1)
    }

    @Test func aRatingLeftByTheClimbersDeletion_isRemoved() async throws {
        try world.switchOn()
        let climb = world.climb(HealthSaveWorld.session(effort: 4))
        try await world.saver.run(world.service)
        store.climberDeletes(world.sync(climb.id))
        #expect(!store.leftRatings.isEmpty)

        try await world.saver.run(world.service)
        #expect(store.leftRatings.isEmpty)
    }

    @Test func aLongerLengthThatAWatchWorkoutOverlaps_removesOurs() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        world.watch(from: 30, to: 25)

        world.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 75))
        try await world.saver.run(world.service)
        #expect(store.own.isEmpty && store.saves.count == 1)
    }

    @Test func switchedOffDuringARun_writesNothing() async throws {
        try world.switchOn()
        world.climb()
        let (memory, partition) = (world.memory, world.service.partition)
        world.service.whileListing = { try? memory.update(partition) { $0.switchOff() } }

        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty)
    }

    @Test func switchingOff_isKept_andForgetsNoOtherWorkouts() async throws {
        try world.switchOn()
        world.climb()
        store.readingRefused = true
        try await world.saver.confirmNoOtherWorkouts(world.service)
        try await world.saver.switchOff(world.service)

        #expect(try !world.memory.read(world.service.partition).isOn)
        try await world.saver.run(world.service)
        #expect(store.saves.isEmpty)
        try await world.saver.switchOn(world.service)
        #expect(try await world.saver.status(world.service) == .seesNoOthers)
    }

    /// The account's own workout found in Health is kept in step (after a reinstall this phone does not know it wrote
    /// it), but nothing is added for a session ended elsewhere.
    @Test func versionsOfASessionEndedElsewhere_areTidied_notAdded() async throws {
        try world.switchOn()
        let theirs = HealthSaveWorld.session(from: 300, to: 240)
        world.service.list = [theirs]
        store.own = [1, 2].map {
            HealthOwnWorkout(id: UUID(), sync: world.sync(theirs.id), version: $0, start: theirs.start, end: theirs.end)
        }
        try await world.saver.run(world.service)
        #expect(store.own.map(\.version) == [2] && store.saves.isEmpty)
    }

    @Test func theMemory_isKeptOutOfBackups() throws {
        try world.switchOn()
        let file = world.memory.directory.appending(path: "\(world.service.partition).json")
        #expect(try file.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup == true)
    }

    @Test func aSessionEndedElsewhere_isNotWritten_andOneEndedHereFoundByItsTimes() async throws {
        try world.switchOn()
        let elsewhere = HealthSaveWorld.session(from: 300, to: 240)
        let here = HealthSaveWorld.session(from: 100, to: 40)
        world.service.list = [elsewhere, here]
        // Ended through the older route, which does not say which activity it became.
        try world.saver.noteEnded(HealthEndedSession(start: HealthTestData.ago(105), end: HealthTestData.ago(40)), world.service)

        try await world.saver.run(world.service)
        #expect(store.saves.map(\.sync) == [world.sync(here.id)])
    }

    @Test func endedSessions_areForgottenAfterAYear() throws {
        var state = HealthSaveState()
        state.note(HealthEndedSession(start: HealthTestData.ago(600_000), end: HealthTestData.ago(599_000)), now: HealthTestData.now)
        state.note(HealthEndedSession(start: HealthTestData.ago(100), end: HealthTestData.ago(40)), now: HealthTestData.now)
        #expect(state.ended.count == 1)
    }

    @Test func aKeyThatStopsWorking_keepsSavingOn() throws {
        let instance = URL(string: "https://wall.example")!
        let health = HealthMemory(directory: world.memory.directory)
        let partition = HealthMemory.partition(instance: instance, account: UUID())
        try health.saved.update(partition) { $0.isOn = true }

        health.forget(instance: instance, keepsSaving: true)
        #expect(try health.saved.read(partition).isOn)
        health.forget(instance: instance)
        #expect(try !health.saved.read(partition).isOn)
    }

    @Test func theWorkout_carriesTheTimeZone() async throws {
        try world.switchOn()
        world.climb()
        try await world.saver.run(world.service)
        #expect(store.saves.first?.timeZone == TimeZone.current.identifier)
    }
}

/// Counts how many works ran at once.
private actor Overlaps {
    private var now = 0
    private(set) var most = 0

    func enter() {
        now += 1
        most = max(most, now)
    }

    func leave() {
        now -= 1
    }
}
