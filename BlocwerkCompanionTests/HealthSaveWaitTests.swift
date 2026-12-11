import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// What does not wait, or cannot be done now: a count given while a run writes, a body weight Health cannot say, and a
/// device mark that cannot be read.
struct HealthSaveWaitTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func kcal(_ attempts: Int) -> Double {
        ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: 3_600, kilograms: 70)
    }

    @Test func attemptsGivenWhileARunWrites_areKeptAtOnce_andWrittenAfterIt() async throws {
        try world.switchOn()
        let climb = world.climb()
        let ended = HealthEndedSession(start: climb.startedAt, end: climb.lastEventAt, activity: climb.id)
        let (saver, service, store) = (world.saver, world.service, world.store)
        let given = FakeTaskBox()
        let keptMidRun = Mutex<Int?>(nil)
        store.duringSave = {
            store.duringSave = nil
            given.task = try? saver.noteAttempts(30, of: ended, service)
            keptMidRun.withLock { $0 = saver.counted(climb.id, service) }
        }

        try await saver.run(service)
        try await given.task?.value

        #expect(keptMidRun.withLock { $0 } == 30)
        #expect(store.energy.map(\.kilocalories) == [kcal(3)])
        try await saver.run(service)
        #expect(store.own.count == 1 && store.energy.map(\.kilocalories) == [kcal(30)])
    }

    @Test func aWeightHealthCannotSay_isAskedOncePerRun_andEveryWorkoutWaits() async throws {
        try world.switchOn()
        let climbs = (0..<3).map { HealthSaveWorld.session(from: 50 + Double($0) * 40, to: 20 + Double($0) * 40) }
        world.climbs(climbs)
        store.failsWeight = true

        await #expect(throws: (any Error).self) { try await world.saver.run(world.service) }

        #expect(store.weightReads == 1 && store.saves.isEmpty)
        for climb in climbs {
            if case .failed(_)? = world.saver.outcome(of: climb.id, world.service) {} else {
                Issue.record("expected a failed outcome")
            }
        }
        store.failsWeight = false
        try await world.saver.run(world.service)
        #expect(store.weightReads == 2 && store.saves.count == 3)
    }

    @Test func withoutTheDeviceMark_onlyAnUnmarkedWorkoutIsOffered() async throws {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        let unmarked = HealthSaver(store: store, memory: world.memory, now: { HealthTestData.now }, device: { nil })

        #expect(world.saver.offersAttempts(of: climb.id, world.service))
        #expect(!unmarked.offersAttempts(of: climb.id, world.service))
        try world.memory.update(world.service.partition) { $0.records[climb.id]?.device = nil }
        #expect(unmarked.offersAttempts(of: climb.id, world.service))
    }
}
