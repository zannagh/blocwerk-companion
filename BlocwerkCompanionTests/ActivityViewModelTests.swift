import Foundation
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
        let summary = try #require(model.selectedDay)
        #expect(summary.day == day)
        #expect(!summary.isEmpty)
        #expect(summary.durationMinutes == model.content?.activities.first?.durationMinutes)
        model.closeDay()
        #expect(model.selectedDay == nil)
    }

    @Test func aDayWithNothingIsEmpty() async throws {
        let model = model()
        await model.load()
        await model.select(day: CalendarDay(year: 2001, month: 1, day: 1))
        #expect(model.selectedDay?.isEmpty == true)
        #expect(model.selectedDay?.durationMinutes == nil)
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
        model.select(year: 2024)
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
