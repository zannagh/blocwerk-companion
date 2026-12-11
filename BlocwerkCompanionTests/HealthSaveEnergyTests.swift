import Foundation
import Testing
@testable import Blocwerk

/// The estimated energy written with a workout: which attempts and weight it uses, that it goes only with an allowed
/// workout write, and that an edit replaces it.
struct HealthSaveEnergyTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    /// The default session: an hour.
    private func kcal(_ attempts: Int, minutes: Double = 60, kg: Double = 70) -> Double {
        ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: minutes * 60, kilograms: kg)
    }

    /// A session ended here with `logged` attempts, and the climber's answer to the question.
    @discardableResult
    private func climbed(
        in world: HealthSaveWorld, logged: Int?, entered: Int?, boulders: Int = 3
    ) async throws -> HealthSyncActivity {
        try world.switchOn()
        let climb = HealthSaveWorld.session(boulders: boulders)
        world.service.list = [climb]
        let ended = HealthEndedSession(start: climb.startedAt, end: climb.lastEventAt, activity: climb.id, logged: logged)
        try world.saver.noteEnded(ended, world.service)
        if let entered {
            try await world.saver.noteAttempts(entered, of: ended, world.service).value
        }
        return climb
    }

    @Test func theHigherOfLoggedAndEntered_isWritten_andASkipKeepsWhatWasLogged() async throws {
        for (logged, entered, used) in [(12, 30, 30), (40, 10, 40), (12, nil, 12)] as [(Int, Int?, Int)] {
            let world = HealthSaveWorld()
            let climb = try await climbed(in: world, logged: logged, entered: entered)

            try await world.saver.run(world.service)

            #expect(world.store.energy.map(\.kilocalories) == [kcal(used)])
            #expect(world.saver.energy(of: climb.id, world.service) == Int(kcal(used).rounded()))
        }
    }

    @Test func withNoLoggedCount_theBouldersAreTheFloor() async throws {
        try await climbed(in: world, logged: nil, entered: nil, boulders: 8)
        try await world.saver.run(world.service)
        #expect(store.energy.map(\.kilocalories) == [kcal(8)])
    }

    @Test func theWeight_fromHealthThenEnteredThenSeventy() async throws {
        for (health, entered, used) in [(82.0, 64.0, 82.0), (nil, 64, 64), (nil, nil, 70)] as [(Double?, Double?, Double)] {
            let world = HealthSaveWorld(weight: entered)
            world.store.healthWeight = health
            try await climbed(in: world, logged: 20, entered: nil)

            try await world.saver.run(world.service)

            #expect(world.store.energy.map(\.kilocalories) == [kcal(20, kg: used)])
        }
    }

    @Test func energyNotAllowed_writesTheWorkoutWithout() async throws {
        store.maySaveEnergy = false
        let climb = try await climbed(in: world, logged: 20, entered: nil)

        try await world.saver.run(world.service)

        #expect(store.saves.count == 1 && store.saves.first?.energy == nil && store.energy.isEmpty)
        #expect(world.saver.energy(of: climb.id, world.service) == nil)
    }

    @Test func withoutReadAccess_noEnergyIsWritten() async throws {
        store.readingRefused = true
        try await climbed(in: world, logged: 20, entered: 30)

        try await world.saver.run(world.service)

        #expect(store.saves.isEmpty && store.energy.isEmpty)
    }

    @Test func withoutReadAccess_anEditLeavesTheEnergyAsItWas() async throws {
        let climb = try await climbed(in: world, logged: 20, entered: nil)
        try await world.saver.run(world.service)
        store.readingRefused = true
        world.service.list = [HealthSaveWorld.session(climb.id, revision: 2, typed: 30)]

        try await world.saver.run(world.service)

        #expect(store.saves.count == 1)
        #expect(store.energy.map(\.version) == [1] && store.energy.map(\.kilocalories) == [kcal(20)])
    }

    @Test(arguments: [true, false])
    func anEdit_replacesTheEnergy_withTheEnteredAttempts(healthReplaces: Bool) async throws {
        store.replacesOlder = healthReplaces
        let climb = try await climbed(in: world, logged: 12, entered: 30)
        try await world.saver.run(world.service)
        world.service.list = [HealthSaveWorld.session(climb.id, revision: 2, typed: 30)]

        try await world.saver.run(world.service)

        #expect(store.saves.count == 2 && store.own.count == 1)
        #expect(store.energy.map(\.version) == [2])
        #expect(store.energy.map(\.kilocalories) == [kcal(30, minutes: 30)])
        #expect(world.saver.energy(of: climb.id, world.service) == Int(kcal(30, minutes: 30).rounded()))
    }

    @Test(arguments: [true, false])
    func aWorkoutFailingAfterItsEnergy_leavesNoneOfIt_andTheRetryWritesItOnce(healthReplaces: Bool) async throws {
        store.replacesOlder = healthReplaces
        let climb = try await climbed(in: world, logged: 12, entered: nil)
        try await world.saver.run(world.service)
        world.service.list = [HealthSaveWorld.session(climb.id, revision: 2, typed: 30)]
        store.failsAfterEnergy = true

        _ = try? await world.saver.run(world.service)

        #expect(!store.energy.contains { $0.version == 2 })
        store.failsAfterEnergy = false
        try await world.saver.run(world.service)
        #expect(store.energy.map(\.version) == [2] && store.energy.map(\.kilocalories) == [kcal(12, minutes: 30)])
    }

    @Test func attemptsCountedAfterTheSave_writeTheWorkoutAgain() async throws {
        let climb = try await climbed(in: world, logged: 12, entered: nil)
        try await world.saver.run(world.service)
        #expect(store.energy.map(\.kilocalories) == [kcal(12)])
        let ended = HealthEndedSession(start: climb.startedAt, end: climb.lastEventAt, activity: climb.id)

        try await world.saver.noteAttempts(30, of: ended, world.service).value
        try await world.saver.run(world.service)
        try await world.saver.run(world.service)

        #expect(store.saves.count == 2 && store.own.count == 1)
        #expect(store.energy.count == 1 && store.energy.map(\.kilocalories) == [kcal(30)])
    }

    @Test func healthUnreadableForTheWeight_theWorkoutWaits() async throws {
        store.failsWeight = true
        let climb = try await climbed(in: world, logged: 12, entered: nil)

        _ = try? await world.saver.run(world.service)

        #expect(store.saves.isEmpty)
        if case .failed(_)? = world.saver.outcome(of: climb.id, world.service) {} else {
            Issue.record("expected a failed outcome")
        }
        store.failsWeight = false
        try await world.saver.run(world.service)
        #expect(store.energy.map(\.kilocalories) == [kcal(12)])
    }

    @Test func removingTheWorkout_removesItsEnergy() async throws {
        try await climbed(in: world, logged: 12, entered: nil)
        try await world.saver.run(world.service)

        try await world.saver.removeAll(world.service)

        #expect(store.own.isEmpty && store.energy.isEmpty)
    }

    @Test func savingSwitchedOn_asksForTheNewTypesAgain() async throws {
        try await world.saver.askForNewTypes(world.service)
        #expect(store.accessRequests == 0)
        try world.switchOn()
        try await world.saver.askForNewTypes(world.service)
        #expect(store.accessRequests == 1)
    }
}
