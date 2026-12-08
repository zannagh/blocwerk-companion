import Foundation
import Testing
@testable import Blocwerk

/// Switching off without the instance, a reinstall, and the count in the settings.
struct HealthSwitchTests {
    private let world = HealthWorld()
    private var source: FakeHealthWorkoutSource { world.source }
    private var service: FakeHealthService { world.service }
    private var sync: HealthSync { world.sync }

    init() {
        world.service.list = [HealthTestData.activity(from: 100, to: 40)]
        world.source.workouts = [HealthTestData.workout(from: 110, to: 30)]
    }

    @Test func offline_theSwitchStaysShownAndSwitchesOffAtOnce() async throws {
        try await sync.switchOn(service)
        service.offline = true
        #expect(try await sync.status(service) == .on)

        #expect(try await sync.switchOff(service) == false)
        #expect(try await sync.status(service) == .offPending)

        service.offline = false
        // The same instant, written a little differently.
        service.since = HealthTestData.now.addingTimeInterval(0.0004)
        #expect(try await sync.run(service) == 0)
        #expect(!service.enabled)
        #expect(service.sent.isEmpty)
        #expect(try await sync.status(service) == .off)
    }

    @Test func offline_savingStaysShownAsOn() async throws {
        let phone = HealthSaveWorld()
        try phone.switchOn()
        phone.service.offline = true

        #expect(try await phone.saver.status(phone.service) != .unavailable)
        #expect(phone.saver.isOn(phone.service))
        try await phone.saver.switchOff(phone.service)
        #expect(!phone.saver.isOn(phone.service))
    }

    @Test func aLaterOptIn_isNotUndoneByAnOldSwitchOff() async throws {
        try await sync.switchOn(service)
        service.offline = true
        try await sync.switchOff(service)

        // Switched off and on again from another device meanwhile.
        service.offline = false
        service.since = HealthTestData.now.addingTimeInterval(60)
        try await sync.run(service)

        #expect(service.enabled)
        #expect(try await sync.status(service) == .offHere)
    }

    @Test func switchingOnAgain_dropsThePendingSwitchOff() async throws {
        try await sync.switchOn(service)
        service.offline = true
        try await sync.switchOff(service)
        service.offline = false

        try await sync.switchOn(service)
        try await sync.run(service)

        #expect(service.enabled)
        #expect(try await sync.status(service) == .on)
    }

    @Test func aForgottenKey_keepsThePendingSwitchOff() async throws {
        let instance = URL(string: "https://wall.example")!
        let partition = HealthMemory.partition(instance: instance, account: UUID())
        try world.memory.update(partition) { $0.pendingOff = true }

        world.memory.forget(instance: instance, keepsSaving: true)
        #expect(world.memory.read(partition).pendingOff == true)

        // Signing out keeps it too: it is sent when this account signs in again.
        world.memory.forget(instance: instance)
        #expect(world.memory.read(partition).pendingOff == true)
        #expect(world.memory.hasPendingOff(instance: instance))
    }

    @Test func afterAReinstall_oldActivitiesAreOnlyOffered() async throws {
        // Opted in ten days ago; one activity from then was undone, which the new install cannot know.
        service.enabled = true
        service.since = HealthTestData.now.addingTimeInterval(-10 * 86_400)
        let old = HealthTestData.activity(from: 5_000, to: 4_940)
        service.list.append(old)
        source.workouts.append(HealthTestData.workout(from: 5_000, to: 4_940))
        let fresh = world.reinstalled()
        #expect(try await fresh.status(service) == .offHere)

        try await fresh.switchOn(service)

        #expect(try await fresh.run(service) == 1)
        #expect(service.sent.map(\.activityId) == [service.list[0].id])
        guard case .choices = try await fresh.offer(for: old.id, service) else {
            Issue.record("the old activity is not offered")
            return
        }
    }

    @Test func aSwitchOffStillOnItsWay_cannotLandAfterASwitchOn() async throws {
        try await sync.switchOn(service)
        service.offline = true
        try await sync.switchOff(service)
        service.offline = false
        let entered = AsyncStream<Void>.makeStream()
        let release = AsyncStream<Void>.makeStream()
        service.beforeOptOut = {
            entered.continuation.yield()
            for await _ in release.stream { break }
        }

        async let finishing: Void = sync.finishSwitchOff(service)
        for await _ in entered.stream { break }
        async let switching: Void = sync.switchOn(service)
        // Long enough for the switch-on to reach the instance, were it not held back.
        try await Task.sleep(for: .milliseconds(200))
        release.continuation.yield()
        _ = try await (finishing, switching)

        #expect(service.enabled)
        #expect(try await sync.status(service) == .on)
    }

    @Test func deletingFromADeviceThatIsOff_neverSwitchesOnOrSends() async throws {
        service.enabled = true
        service.since = HealthTestData.ago(60)
        #expect(try await sync.status(service) == .offHere)

        #expect(try await sync.switchOff(service))

        #expect(!service.enabled)
        #expect(service.sent.isEmpty)
        #expect(source.accessRequests == 0)
    }

    @Test func memoryFromAnEarlierVersion_stillReads() throws {
        let json = Data(#"{"isOn":true,"declined":[],"sentEfforts":[]}"#.utf8)

        let state = try JSONDecoder().decode(HealthMemoryState.self, from: json)

        #expect(state.isOn && state.onSince == nil && state.pendingOff == nil)
    }

    @Test func theCount_isOfActivitiesTimedByHealth() async throws {
        #expect(try await sync.timedActivities(service) == nil)
        try await sync.switchOn(service)
        service.list.append(HealthTestData.activity(from: 300, to: 250, source: "Health"))

        #expect(try await sync.timedActivities(service)?.count == 1)
        #expect(HealthMessage.timed(1, since: HealthTestData.now).hasPrefix("1 activity "))
        #expect(HealthMessage.timed(2, since: HealthTestData.now).hasPrefix("2 activities "))
    }
}
