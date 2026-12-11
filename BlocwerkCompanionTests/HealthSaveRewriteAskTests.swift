import Foundation
import Testing
@testable import Blocwerk

/// A count given after the workout was written asks for a new version: noted with the count, so that the ask outlives
/// the app being closed before it was taken up, and an ask that fails.
struct HealthSaveRewriteAskTests {
    private let world = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { world.store }

    private func kcal(_ attempts: Int) -> Double {
        ClimbingEnergyEstimate.kilocalories(attempts: attempts, session: 3_600, kilograms: 70)
    }

    /// A saved climb, and the count of 30 given on it while `world.saver` is busy, so that its ask waits.
    private func countedWhileBusy() async throws -> (ask: Task<Void, any Error>, busy: HealthSaverBusy) {
        try world.switchOn()
        let climb = world.climb()
        try await world.saver.run(world.service)
        let busy = await HealthSaverBusy(world.saver)
        let ended = HealthEndedSession(start: climb.startedAt, end: climb.lastEventAt, activity: climb.id)
        let ask = try world.saver.noteAttempts(30, of: ended, world.service)
        return (ask, busy)
    }

    private func asks() throws -> [Bool?] {
        try world.memory.read(world.service.partition).ended.map(\.rewriteAsked)
    }

    @Test func anAskCutOffByTheAppClosing_isTakenUpByTheNextRun() async throws {
        let (ask, busy) = try await countedWhileBusy()
        let device = world.device
        // Opened again: another saver over the same records, the first one's ask never taken up.
        let reopened = HealthSaver(store: store, memory: world.memory, now: { HealthTestData.now }, device: { device }, weight: { nil })

        try await reopened.run(world.service)

        #expect(store.saves.count == 2 && store.own.count == 1)
        #expect(store.energy.map(\.kilocalories) == [kcal(30)])
        #expect(try asks() == [nil])
        try await busy.end()
        try await ask.value
        try await reopened.run(world.service)
        #expect(store.saves.count == 2)
    }

    @Test func anAskThatFails_staysNoted_andTheNextRunTakesItUp() async throws {
        let (ask, busy) = try await countedWhileBusy()
        let file = world.memory.directory.appending(path: "\(world.service.partition).json").path(percentEncoded: false)
        try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file)

        try await busy.end()
        await #expect(throws: (any Error).self) { try await ask.value }

        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file)
        #expect(try asks() == [true])
        try await world.saver.run(world.service)
        #expect(store.saves.count == 2 && store.energy.map(\.kilocalories) == [kcal(30)])
        #expect(try asks() == [nil])
    }
}
