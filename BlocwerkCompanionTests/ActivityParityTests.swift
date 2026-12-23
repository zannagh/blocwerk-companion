import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ActivityParityTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000)
    private let wall = MeWall(id: UUID(), name: "Home", memberCount: 1, hasPhoto: false, photoSha: nil)

    @Test func aDayIsHeadedAsOnTheWeb() {
        #expect(ActivityFormat.dayTitle(CalendarDay(year: 2026, month: 8, day: 27)) == "Thursday, 27 Aug 2026")
        #expect(ActivityFormat.dayTitle(CalendarDay(year: 2026, month: 11, day: 1)) == "Sunday, 1 Nov 2026")
    }

    @Test func trainingSaysItsTotalOverAllSets() {
        func hangs(_ sets: Int, _ seconds: Double, weight: Double = 0) -> String {
            ActivityFormat.hangboard(HangboardSession(
                id: UUID(), edgeSizeMm: 20, additionalWeightKg: weight, durationSeconds: seconds, sets: sets, timestamp: now, notes: nil))
        }
        func pullups(_ sets: Int, _ reps: Int) -> String {
            ActivityFormat.pullupName(PullupSession(
                id: UUID(), repetitions: reps, additionalWeightKg: 0, sets: sets, timestamp: now, notes: nil))
        }
        #expect(hangs(5, 50.2) == "5 sets, 50 s in all")
        #expect(hangs(1, 10, weight: 5) == "1 set, 10 s +5 kg")
        #expect(pullups(3, 15) == "3 sets, 15 reps in all")
        #expect(pullups(1, 1) == "1 set, 1 rep")
    }

    @Test func aSessionThatStartedSaysSoAndOneThatFailedSaysWhy() async {
        let started = ActivityViewModel(
            service: FixtureActivityService(now: now), today: CalendarDay.today(now: now))
        #expect(await started.startSession(on: wall))
        #expect(started.notice == nil)
        let failing = ActivityViewModel(service: RefusingStartService(), today: CalendarDay.today(now: now))
        #expect(await failing.startSession(on: wall) == false)
        #expect(failing.notice == "Could not start the session. Check your connection and try again.")
    }

    /// The page was read before a session in a gym was started elsewhere: starting on a wall would end that one.
    @Test func aSessionStartedElsewhereIsNotEndedByAStart() async {
        let gym = ClimbingSession(id: UUID(), wallId: nil, startedAt: now, endedAt: nil, wallName: nil)
        let service = SessionStubService(active: gym, answer: gym)
        let model = ActivityViewModel(service: service, today: CalendarDay.today(now: now))
        let key = model.startRequestId
        #expect(await model.startSession(on: wall) == false)
        #expect(!service.calls.contains("start") && model.startRequestId != key)
        #expect(model.notice == ActivityViewModel.alreadyRunning && model.content?.session?.id == gym.id)
    }

    @Test func nothingStartsWhenTheInstanceCannotSayWhetherOneRuns() async {
        let service = SessionStubService(isOffline: true)
        let model = ActivityViewModel(service: service, today: CalendarDay.today(now: now))
        #expect(await model.startSession(on: wall) == false)
        #expect(service.calls == ["active"])
        #expect(model.notice == "Could not start the session. Check your connection and try again.")
    }
}

private struct RefusingStartService: ActivityService {
    private var base: FixtureActivityService { FixtureActivityService(now: Date(timeIntervalSince1970: 1_795_000_000)) }
    var cacheIdentity: String { "refusing" }
    func progression() async throws -> Progression { try await base.progression() }
    func activities() async throws -> [ActivitySummary] { try await base.activities() }
    func activity(_ id: UUID) async throws -> ActivityDetail? { try await base.activity(id) }
    func grid() async throws -> [DayActivity] { try await base.grid() }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { throw URLError(.notConnectedToInternet) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}
