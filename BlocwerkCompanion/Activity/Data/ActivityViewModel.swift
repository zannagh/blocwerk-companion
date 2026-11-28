import Foundation
import Observation

/// The Activity page: loads the grid, progression, activities and the live session together, and handles the day
/// card and deleting a training session. Writes go through the service; every one reloads what it changed.
@MainActor
@Observable
final class ActivityViewModel {
    private(set) var state = ActivityLoadState<ActivityContent>.loading
    private(set) var years: [Int] = []
    private(set) var selectedYear = CalendarDay.today().year
    private(set) var selectedDay: DaySummary?
    var chartSpan = 5
    var notice: String?

    let service: any ActivityService
    private let today: CalendarDay

    init(service: any ActivityService, today: CalendarDay = .today()) {
        self.service = service
        self.today = today
    }

    var content: ActivityContent? {
        if case .loaded(let content) = state {
            return content
        }
        return nil
    }

    var yearGrid: ContributionGrid? {
        content.map { ContributionGrid(year: selectedYear, days: $0.grid) }
    }

    var chartData: ProgressionChartData? {
        content.map { ProgressionChartData(progression: $0.progression, gradeSpan: chartSpan) }
    }

    func load() async {
        if case .failed = state {
            state = .loading
        }
        do {
            async let grid = service.grid()
            async let progression = service.progression()
            async let activities = service.activities()
            async let session = service.activeSession()
            let loaded = ActivityContent(
                grid: try await grid, progression: try await progression,
                activities: try await activities, session: try await session)
            years = ContributionGrid.years(in: loaded.grid, today: today)
            if !years.contains(selectedYear) {
                selectedYear = ContributionGrid.initialYear(of: years, today: today)
            }
            state = .loaded(loaded)
        } catch is CancellationError {
            return
        } catch {
            state = .failed(ActivityError.message(for: error, doing: "load your activity"))
        }
    }

    func select(year: Int) {
        selectedYear = year
    }

    func widenChart(by step: Int) {
        chartSpan = min(max(chartSpan + step, ProgressionChartData.spanRange.lowerBound), ProgressionChartData.spanRange.upperBound)
    }

    func select(day: CalendarDay) async {
        guard let content else {
            return
        }
        let ids = content.activities.filter { $0.date == day }.map(\.id)
        var details: [ActivityDetail] = []
        for id in ids {
            if let detail = try? await service.activity(id) {
                details.append(detail)
            }
        }
        selectedDay = DaySummary(day: day, details: details)
    }

    func closeDay() {
        selectedDay = nil
    }

    func deleteHangboard(_ id: UUID) async {
        await run("delete the session") { try await self.service.deleteHangboard(id) }
    }

    func deletePullups(_ id: UUID) async {
        await run("delete the session") { try await self.service.deletePullups(id) }
    }

    private func run(_ action: String, _ work: () async throws -> Void) async {
        do {
            try await work()
            await load()
            if let day = selectedDay?.day {
                await select(day: day)
            }
        } catch {
            notice = ActivityError.message(for: error, doing: action)
        }
    }
}
