import Foundation
import Testing
@testable import Blocwerk

/// What is sent by itself: refusals, a hand pick, and a workout that covers too little.
struct HealthSendingTests {
    private let world = HealthWorld()
    private var source: FakeHealthWorkoutSource { world.source }
    private var service: FakeHealthService { world.service }
    private var sync: HealthSync { world.sync }

    init() {
        world.service.list = [HealthTestData.activity(from: 100, to: 40)]
        world.source.workouts = [HealthTestData.workout(from: 110, to: 30)]
    }

    @Test(arguments: ["typed", "overlap", ""])
    func refusedTimes_areNotSentAgain(reason: String) async throws {
        try await sync.switchOn(service)
        service.result = .refused(reason)

        #expect(try await sync.run(service) == 0)
        #expect(try await sync.run(service) == 0)

        #expect(service.sent.count == 1)
    }

    @Test func refusedTimes_areSentAgainOnceTheWorkoutOrAnActivityThereChanges() async throws {
        try await sync.switchOn(service)
        let other = HealthTestData.activity(from: 31, to: 10, typed: true)
        service.list.append(other)
        service.results = [.refused("overlap")]
        try await sync.run(service)

        service.list.removeLast()
        #expect(try await sync.run(service) == 1)

        service.results = [.refused("overlap")]
        try await sync.run(service)
        source.workouts = [HealthTestData.workout(from: 105, to: 35)]
        #expect(try await sync.run(service) == 1)
        #expect(service.sent.count == 4)
    }

    @Test func aStaleRevision_isReadAgainAndSentOnce() async throws {
        try await sync.switchOn(service)
        service.results = [.refused("stale")]

        #expect(try await sync.run(service) == 1)
        #expect(service.sent.count == 2)
    }

    @Test func stillStale_triesAgainOnTheNextRun() async throws {
        try await sync.switchOn(service)
        service.results = [.refused("stale"), .refused("stale")]

        #expect(try await sync.run(service) == 0)
        #expect(try await sync.run(service) == 1)
    }

    @Test func switchedOffForTheAccount_stopsTheRun() async throws {
        try await sync.switchOn(service)
        service.list.append(HealthTestData.activity(from: 1_000, to: 940))
        source.workouts.append(HealthTestData.workout(from: 1_000, to: 940))
        service.result = .refused("notEnabled")

        try await sync.run(service)

        #expect(service.sent.count == 1)
    }

    @Test func aWorkoutCoveringLittleOfTheLog_isOfferedOnly() async throws {
        try await sync.switchOn(service)
        source.workouts = [HealthTestData.workout(from: 100, to: 90)]

        #expect(try await sync.run(service) == 0)
        guard case .choices(let spans) = try await sync.offer(for: service.list[0].id, service) else {
            Issue.record("no choice offered")
            return
        }
        #expect(spans.count == 1)
    }

    @Test func coveringExactlyHalfTheLog_isApplied() async throws {
        try await sync.switchOn(service)
        source.workouts = [HealthTestData.workout(from: 100, to: 70)]

        #expect(try await sync.run(service) == 1)
    }

    @Test func aSecondUnderHalf_isNot() async throws {
        try await sync.switchOn(service)
        source.workouts = [HealthTestData.workout(from: 100, to: 70 + 1.0 / 60)]

        #expect(try await sync.run(service) == 0)
    }

    @Test func aLogUnderAMinute_needsNoCover() async throws {
        try await sync.switchOn(service)
        service.list = [HealthTestData.activity(from: 60, to: 59.5)]
        source.workouts = [HealthTestData.workout(from: 90, to: 30)]

        #expect(try await sync.run(service) == 1)
    }

    @Test func theBreakBetweenJoinedWorkouts_isNotCovered() async throws {
        try await sync.switchOn(service)
        // 10 and 10 of 60 logged minutes; the span from 100 to 60 would be two thirds.
        source.workouts = [HealthTestData.workout(from: 100, to: 90), HealthTestData.workout(from: 70, to: 60)]

        #expect(try await sync.run(service) == 0)
    }

    @Test func refusalsOfActivitiesNoLongerListed_areDropped() async throws {
        try await sync.switchOn(service)
        service.result = .refused("typed")
        try await sync.run(service)
        #expect(world.memory.read(service.partition).refused?.count == 1)

        service.list = []
        try await sync.run(service)

        #expect(world.memory.read(service.partition).refused?.isEmpty == true)
    }

    @Test func aHandPick_isNotReplacedByTheOtherWorkout() async throws {
        try await sync.switchOn(service)
        service.list = [HealthTestData.activity(from: 200, to: 20)]
        let first = HealthTestData.workout(from: 200, to: 150)
        let second = HealthTestData.workout(from: 110, to: 20)
        source.workouts = [first, second]
        let span = WorkoutSpan.joining([first])[0]
        #expect(try await sync.use(span, for: service.list[0].id, service) == .saved)

        source.workouts = [second]
        #expect(try await sync.run(service) == 0)

        source.workouts = [first, second]
        #expect(try await sync.run(service) == 1)
        #expect(service.sent.last?.end == first.end)
    }

    @Test func aHandPickOnAChangedActivity_isSentAgainWithTheFreshRevision() async throws {
        try await sync.switchOn(service)
        service.results = [.refused("stale")]
        let span = WorkoutSpan.joining(source.workouts)[0]

        #expect(try await sync.use(span, for: service.list[0].id, service) == .saved)
        #expect(service.sent.count == 2)
    }
}
