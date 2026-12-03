import Foundation
import Testing
@testable import Blocwerk

struct HealthSyncTests {
    private let source = FakeHealthWorkoutSource()
    private let service = FakeHealthService()
    private let sync: HealthSync

    init() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "health-\(UUID().uuidString)", directoryHint: .isDirectory)
        sync = HealthSync(source: source, memory: HealthMemory(directory: directory), now: { HealthTestData.now })
        service.list = [HealthTestData.activity(from: 100, to: 40)]
        source.workouts = [HealthTestData.workout(from: 110, to: 30)]
    }

    @Test func switchedOff_nothingIsReadOrSent() async throws {
        #expect(try await sync.run(service) == 0)
        service.enabled = true
        service.since = HealthTestData.now
        #expect(try await sync.run(service) == 0)
        #expect(service.sent.isEmpty)
    }

    @Test func anInstanceWithoutTheRoutes_showsNothingAndChangesNothing() async throws {
        service.supported = false

        #expect(try await sync.status(service) == .unavailable)
        #expect(try await sync.run(service) == 0)
        #expect(try await sync.offer(for: service.list[0].id, service) == .nothing)
        #expect(service.sent.isEmpty)
    }

    @Test func switchingOnAfterTheClimb_stillPicksItUp() async throws {
        try await sync.switchOn(service)

        #expect(try await sync.status(service) == .on)
        #expect(try await sync.run(service) == 1)
        #expect(source.accessRequests == 1)
        #expect(service.sent.first?.end == HealthTestData.ago(30))
    }

    @Test func anEmptyHealth_changesNothing() async throws {
        try await sync.switchOn(service)
        source.workouts = []
        service.list = [HealthTestData.activity(from: 100, to: 40, source: "Health")]

        #expect(try await sync.run(service) == 0)
        #expect(service.sent.isEmpty && service.cleared.isEmpty)
    }

    @Test func olderThanTwoDaysBeforeOptingIn_isNotTouched() async throws {
        try await sync.switchOn(service)
        service.list = [HealthTestData.activity(from: 3_100, to: 3_040)]
        source.workouts = [HealthTestData.workout(from: 3_100, to: 3_040)]

        #expect(try await sync.run(service) == 0)
    }

    @Test func undo_clears_remembers_andAPickByHandBringsItBack() async throws {
        try await sync.switchOn(service)
        let applied = HealthTestData.activity(from: 110, to: 30, source: "Health")
        service.list = [applied]
        try await sync.undo(applied.id, service)
        #expect(service.cleared == [applied.id])

        service.list = [HealthTestData.activity(from: 100, to: 40)]
        #expect(try await sync.run(service) == 0)
        guard case .choices(let spans) = try await sync.offer(for: service.list[0].id, service) else {
            Issue.record("no choice offered")
            return
        }
        #expect(try await sync.use(spans[0], for: service.list[0].id, service) == .saved)
        #expect(try await sync.run(service) == 1)
    }

    @Test func switchingOff_forgets() async throws {
        try await sync.switchOn(service)
        try await sync.switchOff(service)

        #expect(!service.enabled)
        #expect(try await sync.run(service) == 0)
    }
}
