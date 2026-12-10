import Foundation
import Testing
@testable import Blocwerk

/// A second iPhone or iPad on the same account sees the first one's workouts through Health's sync. It never notes,
/// changes or deletes them, whatever it sees and in whatever order the changes arrive.
struct HealthSaveSecondDeviceTests {
    private let phone = HealthSaveWorld()
    private var store: FakeHealthWorkoutStore { phone.store }

    /// The phone wrote a session; the iPad is switched on for the same account and has looked once.
    private func written(effort: Int? = nil) async throws -> (HealthSaveWorld, HealthSyncActivity) {
        try phone.switchOn()
        let climb = phone.climb(HealthSaveWorld.session(effort: effort))
        try await phone.saver.run(phone.service)
        #expect(store.own.count == 1)
        let pad = HealthSaveWorld(besides: phone)
        try pad.switchOn()
        try await pad.saver.run(pad.service)
        return (pad, climb)
    }

    @Test func theFirstDevicesWorkout_isNeitherNotedNorChanged() async throws {
        let (pad, climb) = try await written()
        phone.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 30))

        try await pad.saver.run(pad.service)
        #expect(store.saves.count == 1 && store.own.first?.version == 1)
        #expect(try pad.status(of: climb.id) == nil)
    }

    @Test func removedAndWrittenAgainByTheFirstDevice_staysWritten() async throws {
        let (pad, climb) = try await written()
        phone.watch(from: 110, to: 30)
        try await phone.saver.run(phone.service)
        #expect(store.own.isEmpty)
        try await pad.saver.run(pad.service)

        store.others.removeLast()
        try await phone.saver.run(phone.service)
        try await pad.saver.run(pad.service)
        try await phone.saver.run(phone.service)

        #expect(store.own.count == 1 && store.own.first?.version == 2)
        #expect(try phone.status(of: climb.id) == .saved && pad.status(of: climb.id) == nil)
    }

    /// Health's sync brings the deletion of the old version before the new version.
    @Test func aGapBetweenTheVersions_isNotTakenForTheClimbersDeletion() async throws {
        let (pad, climb) = try await written()
        phone.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 30))
        try await phone.saver.run(phone.service)
        let current = store.own

        store.own = []
        try await pad.saver.run(pad.service)
        store.own = current
        try await pad.saver.run(pad.service)
        try await phone.saver.run(phone.service)

        #expect(store.own == current && store.own.first?.version == 2)
        #expect(try phone.status(of: climb.id) == .saved && pad.status(of: climb.id) == nil)
    }

    @Test func aWatchWorkout_isLeftToTheFirstDevice() async throws {
        let (pad, _) = try await written()
        phone.watch(from: 110, to: 30)

        try await pad.saver.run(pad.service)
        #expect(store.own.count == 1)
    }

    /// The rating's link to its workout has not reached the iPad yet.
    @Test func aRatingWithoutItsLinkYet_isLeftAlone() async throws {
        let (pad, climb) = try await written(effort: 6)
        let unlinked = FakeHealthRating(sync: phone.sync(climb.id), workout: UUID(), effort: 6)
        store.ratings = [unlinked]

        try await pad.saver.run(pad.service)
        #expect(store.ratings == [unlinked] && store.efforts == [6])
    }

    @Test func theFirstDevice_afterAReinstall_takesItsWorkoutBack() async throws {
        let (pad, climb) = try await written()
        let again = HealthSaveWorld(besides: phone, reinstalled: true)
        try again.switchOn()
        phone.climb(HealthSaveWorld.session(climb.id, revision: 2, typed: 30))

        try await pad.saver.run(pad.service)
        try await again.saver.run(again.service)
        #expect(store.own.count == 1 && store.own.first?.version == 2)
        #expect(try again.status(of: climb.id) == .saved && pad.status(of: climb.id) == nil)
    }
}
