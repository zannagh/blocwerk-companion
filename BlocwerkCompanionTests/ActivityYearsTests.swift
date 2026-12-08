import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct ActivityYearsTests {
    private let now = Date(timeIntervalSince1970: 1_795_000_000)

    @Test func theRoutesAreTheServers() {
        #expect(ActivityPaths.activityYears == "/api/v1/me/activity-years")
        #expect(ActivityPaths.grid(year: 2019) == "/api/v1/me/activity-grid/2019")
    }

    @Test func theInstancesYearsAreListedNewestFirst() {
        let today = CalendarDay(year: 2026, month: 12, day: 8)
        #expect(ActivityViewModel.years(listed: [2018, 2024, 2026], grid: [], today: today) == [2026, 2024, 2018])
        #expect(ActivityViewModel.years(listed: [], grid: [], today: today) == [2026])
        let grid = [DayActivity(date: CalendarDay(year: 2025, month: 3, day: 1), intensity: 2)]
        #expect(ActivityViewModel.years(listed: nil, grid: grid, today: today) == [2025])
    }

    @Test func aYearBeyondTheWeeksGridIsReadFromItsRoute() async throws {
        let model = ActivityViewModel(service: FixtureActivityService(now: now), today: CalendarDay.today(now: now))
        await model.load()
        #expect(model.years.last == 2019)
        await model.select(year: 2019)
        let grid = try #require(model.yearGrid)
        #expect(grid.year == 2019)
        #expect(grid.columns.joined().contains { $0.date.year == 2019 && $0.intensity > 0 })
        #expect(model.yearDays[2019] != nil)
    }

    @Test func aYearInsideTheWeeksGridIsNotReadAgain() async {
        let model = ActivityViewModel(service: FixtureActivityService(now: now), today: CalendarDay.today(now: now))
        await model.load()
        await model.select(year: CalendarDay.today(now: now).year - 1)
        #expect(model.yearDays.isEmpty)
    }

    @Test func theAPIReadsTheYearsAndAYear() async throws {
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() {
            case "/api/v1/me/activity-years": (200, Data("[2017,2026]".utf8))
            case "/api/v1/me/activity-grid/2017": (200, Data(#"[{"date":"2017-01-01","intensity":3}]"#.utf8))
            default: (404, Data())
            }
        }
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        #expect(try await service.activityYears() == [2017, 2026])
        #expect(try await service.grid(year: 2017).first?.intensity == 3)
    }

    @Test func anInstanceWithoutTheYearsRouteHasNone() async throws {
        let (session, base) = StubURLProtocol.session { _ in (404, Data()) }
        let service = APIActivityService(client: APIClient(baseURL: base, session: session))
        #expect(try await service.activityYears() == nil)
    }
}
