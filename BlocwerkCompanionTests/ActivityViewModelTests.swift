import Foundation
import Synchronization
import Testing
@testable import Blocwerk

@MainActor
struct ActivityViewModelTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000)

    private func model(session: Bool = false) -> ActivityViewModel {
        ActivityViewModel(
            service: FixtureActivityService(hasActiveSession: session, now: now), today: CalendarDay.today(now: now))
    }

    @Test func loadsEverythingTogether() async throws {
        let model = model(session: true)
        await model.load()
        let content = try #require(model.content)
        #expect(content.activities.count == 8)
        #expect(content.progression.buckets.count == 10)
        #expect(content.session != nil)
        #expect(model.years.contains(CalendarDay.today(now: now).year))
        #expect(model.yearGrid?.year == model.selectedYear)
    }

    @Test func aFailureSaysWhyAndRetriesFromLoading() async {
        let model = ActivityViewModel(service: FailingService())
        await model.load()
        guard case .failed(let message) = model.state else {
            Issue.record("not failed")
            return
        }
        #expect(message == "Could not load your activity. Check your connection and try again.")
    }

    @Test func tappingADayJoinsItsActivities() async throws {
        let model = model()
        await model.load()
        let day = try #require(model.content?.activities.first?.date)
        await model.select(day: day)
        guard case .summary(let summary) = model.dayCard else {
            Issue.record("no summary: \(String(describing: model.dayCard))")
            return
        }
        #expect(summary.day == day)
        #expect(!summary.isEmpty)
        #expect(summary.durationMinutes == model.content?.activities.first?.durationMinutes)
        model.closeDay()
        #expect(model.dayCard == nil)
    }

    @Test func aDayInTheWindowWithNothingIsEmpty() async throws {
        let model = model()
        await model.load()
        let today = CalendarDay.today(now: now)
        await model.select(day: today.adding(days: -40))
        guard case .summary(let summary) = model.dayCard else {
            Issue.record("no summary")
            return
        }
        #expect(summary.isEmpty)
        #expect(summary.durationMinutes == nil)
    }

    @Test func withoutTheDayRouteAnOlderDayIsOlderNotEmpty() async throws {
        let model = ActivityViewModel(service: NoDayRouteService(now: now), today: CalendarDay.today(now: now))
        await model.load()
        let old = CalendarDay.today(now: now).adding(days: -400)
        await model.select(day: old)
        #expect(model.dayCard == .older(old))
    }

    @Test func theDayRouteAnswersAnyDay() async throws {
        let model = model()
        await model.load()
        let old = CalendarDay.today(now: now).adding(days: -400)
        await model.select(day: old)
        guard case .summary(let summary) = model.dayCard else {
            Issue.record("no summary")
            return
        }
        #expect(summary.day == old)
        #expect(summary.isEmpty)
    }

    @Test func aFailedDayIsAnErrorNotNoActivity() async throws {
        let model = ActivityViewModel(service: FailingDetailService(now: now), today: CalendarDay.today(now: now))
        await model.load()
        let day = try #require(model.content?.activities.first?.date)
        await model.select(day: day)
        #expect(model.dayCard == .failed(day, "Could not load this day. Check your connection and try again."))
    }

    @Test func aLateAnswerForAnEarlierTapIsDropped() async throws {
        let service = SlowFirstDetailService(now: now)
        let model = ActivityViewModel(service: service, today: CalendarDay.today(now: now))
        await model.load()
        let days = model.content?.activities.map(\.date) ?? []
        let first = try #require(days.first)
        let second = try #require(days.dropFirst().first)
        let slow = Task { await model.select(day: first) }
        await service.firstRequested()
        await model.select(day: second)
        service.releaseFirst()
        await slow.value
        #expect(model.dayCard?.day == second)
    }

    @Test func zoomStaysBetweenThreeAndTwelveGrades() {
        let model = model()
        (0..<20).forEach { _ in model.widenChart(by: 1) }
        #expect(model.chartSpan == 12)
        (0..<20).forEach { _ in model.widenChart(by: -1) }
        #expect(model.chartSpan == 3)
    }

    @Test func anotherYearRebuildsTheGrid() async {
        let model = model()
        await model.load()
        await model.select(year: 2024)
        #expect(model.yearGrid?.year == 2024)
    }
}

private struct FailingService: ActivityService {
    var cacheIdentity: String { "failing" }
    func progression() async throws -> Progression { throw URLError(.notConnectedToInternet) }
    func activities() async throws -> [ActivitySummary] { [] }
    func activity(_ id: UUID) async throws -> ActivityDetail? { nil }
    func grid() async throws -> [DayActivity] { [] }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { throw URLError(.badURL) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}

private struct FailingDetailService: ActivityService {
    var now: Date
    private var base: FixtureActivityService { FixtureActivityService(now: now) }
    var cacheIdentity: String { "failing-detail" }
    func progression() async throws -> Progression { try await base.progression() }
    func activities() async throws -> [ActivitySummary] { try await base.activities() }
    func activity(_ id: UUID) async throws -> ActivityDetail? { throw URLError(.notConnectedToInternet) }
    func grid() async throws -> [DayActivity] { try await base.grid() }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { throw URLError(.badURL) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}

/// The first `activity` call waits until released; the others answer at once.
private final class SlowFirstDetailService: ActivityService, @unchecked Sendable {
    let now: Date
    private let gate = AsyncGate()
    private let calls = Mutex(0)
    init(now: Date) { self.now = now }
    private var base: FixtureActivityService { FixtureActivityService(now: now) }
    var cacheIdentity: String { "slow-first" }
    func firstRequested() async { await gate.requested() }
    func releaseFirst() { gate.release() }
    func progression() async throws -> Progression { try await base.progression() }
    func activities() async throws -> [ActivitySummary] { try await base.activities() }
    func activity(_ id: UUID) async throws -> ActivityDetail? {
        let number = calls.withLock { value -> Int in value += 1; return value }
        if number == 1 {
            await gate.wait()
        }
        return try await base.activity(id)
    }
    func grid() async throws -> [DayActivity] { try await base.grid() }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { throw URLError(.badURL) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}

/// An instance without `GET /api/v1/me/days/{date}`: the day is joined from the activities, or "older".
private struct NoDayRouteService: ActivityService {
    var now: Date
    private var base: FixtureActivityService { FixtureActivityService(now: now) }
    var cacheIdentity: String { "no-day-route" }
    func progression() async throws -> Progression { try await base.progression() }
    func activities() async throws -> [ActivitySummary] { try await base.activities() }
    func activity(_ id: UUID) async throws -> ActivityDetail? { try await base.activity(id) }
    func grid() async throws -> [DayActivity] { try await base.grid() }
    func activeSession() async throws -> ClimbingSession? { nil }
    func startSession(wallId: UUID) async throws -> ClimbingSession { throw URLError(.badURL) }
    func endSession() async throws {}
    func walls() async throws -> [MeWall] { [] }
    func saveHangboard(_ request: SaveHangboardRequest) async throws {}
    func savePullups(_ request: SavePullupRequest) async throws {}
    func deleteHangboard(_ id: UUID) async throws {}
    func deletePullups(_ id: UUID) async throws {}
}
