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

    @Test func aSessionThatStartedSaysSoAndOneThatFailedSaysWhy() async {
        let started = ActivityViewModel(
            service: FixtureActivityService(now: now), today: CalendarDay.today(now: now))
        #expect(await started.startSession(on: wall))
        #expect(started.notice == nil)
        let failing = ActivityViewModel(service: RefusingStartService(), today: CalendarDay.today(now: now))
        #expect(await failing.startSession(on: wall) == false)
        #expect(failing.notice == "Could not start the session. Check your connection and try again.")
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
