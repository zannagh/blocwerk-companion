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
    private(set) var dayCard: DayCard?
    /// Grids of years older than the 260-week grid reaches, read when picked.
    private(set) var yearDays: [Int: [DayActivity]] = [:]
    /// The year being read after a tap; the grid shown stays until it is there.
    private(set) var loadingYear: Int?
    /// Counts the year taps: an answer for an older tap is dropped.
    private var yearRequest = 0
    var chartSpan = 5
    var notice: String?
    /// The past session open for logging that refused a start: asked what to do about it, in place of a notice.
    var blocking: ClimbingSession?
    var isStartingAfterPast = false
    /// The refused start, repeated once that session is finished.
    @ObservationIgnored var blockedStart: (() async -> Bool)?
    /// False once the instance said it has no route to delete an activity (an older server): the rows stop offering it.
    var canDeleteActivities = true
    /// Whether the instance takes climbs by grade; nil until it answered.
    var takesGrades: Bool?
    /// Sent with every attempt to start a session, so a retry cannot start it twice; new after a start.
    var startRequestId = UUID()
    /// The same for a start in a gym, one for each gym whose start was not answered.
    var gymStartRequestIds: [UUID: UUID] = [:]

    let service: any ActivityService
    /// Read again with every load, as it shares the progression's window and grouping.
    let effort: EffortStatisticsModel
    private let today: CalendarDay
    /// Counts the taps on the grid: an answer that arrives after a newer tap is dropped.
    private var daySelection = 0

    init(service: any ActivityService, today: CalendarDay = .today()) {
        self.service = service
        effort = EffortStatisticsModel(service: service)
        self.today = today
    }

    var content: ActivityContent? {
        if case .loaded(let content) = state {
            return content
        }
        return nil
    }

    var yearGrid: ContributionGrid? {
        content.map { ContributionGrid(year: selectedYear, days: yearDays[selectedYear] ?? $0.grid) }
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
            async let listedYears = service.activityYears()
            let loaded = ActivityContent(
                grid: try await grid, progression: try await progression,
                activities: try await activities, session: try await session)
            years = Self.years(listed: try? await listedYears, grid: loaded.grid, today: today)
            if !years.contains(selectedYear) {
                selectedYear = ContributionGrid.initialYear(of: years, today: today)
            }
            yearDays = [:]
            state = .loaded(loaded)
            if needsRead(selectedYear) {
                _ = await readYear(selectedYear)
            }
            await effort.read()
            await askForGrades()
        } catch is CancellationError {
            return
        } catch {
            state = .failed(ActivityError.message(for: error, doing: "load your activity"))
        }
    }

    /// Shows another year. A year older than the 260-week grid is read first, with `loadingYear` set; the grid shown
    /// stays until it arrives, a failure keeps it, and only the latest of several quick taps is shown.
    func select(year: Int) async {
        yearRequest += 1
        let request = yearRequest
        guard needsRead(year) else {
            loadingYear = nil
            selectedYear = year
            return
        }
        loadingYear = year
        let read = await readYear(year)
        guard request == yearRequest else {
            return
        }
        loadingYear = nil
        if read {
            selectedYear = year
        }
    }

    /// The instance's years (the web's selector, newest first here); from the 260-week grid where it has none.
    static func years(listed: [Int]?, grid: [DayActivity], today: CalendarDay) -> [Int] {
        guard let listed else {
            return ContributionGrid.years(in: grid, today: today)
        }
        return listed.isEmpty ? [today.year] : Set(listed).sorted(by: >)
    }

    /// A year whose first week starts before the 260-week grid and is not read yet.
    private func needsRead(_ year: Int) -> Bool {
        guard let first = content?.grid.first?.date, yearDays[year] == nil else {
            return false
        }
        let jan1 = CalendarDay(year: year, month: 1, day: 1)
        return jan1.adding(days: -jan1.weekday) < first
    }

    /// Reads one year's grid; false (with a notice) when it could not be read.
    private func readYear(_ year: Int) async -> Bool {
        do {
            yearDays[year] = try await service.grid(year: year)
            return true
        } catch is CancellationError {
            return false
        } catch {
            notice = ActivityError.message(for: error, doing: "load \(year)")
            return false
        }
    }

    func widenChart(by step: Int) {
        chartSpan = min(max(chartSpan + step, ProgressionChartData.spanRange.lowerBound), ProgressionChartData.spanRange.upperBound)
    }

    func select(day: CalendarDay) async {
        guard let content else {
            return
        }
        daySelection += 1
        let selection = daySelection
        let card = await card(for: day, in: content)
        if selection == daySelection {
            dayCard = card
        }
    }

    func closeDay() {
        daySelection += 1
        dayCard = nil
    }

    /// The day from the instance's day route; an instance without it gets the day joined from the activities inside
    /// the progression window, and "older" before it.
    private func card(for day: CalendarDay, in content: ActivityContent) async -> DayCard {
        do {
            if let response = try await service.day(day) {
                return .summary(DaySummary(response: response))
            }
        } catch is CancellationError {
            return dayCard ?? .summary(DaySummary(day: day, details: []))
        } catch {
            return .failed(day, ActivityError.message(for: error, doing: "load this day"))
        }
        if day < today.adding(days: -content.progression.windowDays) {
            return .older(day)
        }
        return await derivedCard(for: day, in: content)
    }

    private func derivedCard(for day: CalendarDay, in content: ActivityContent) async -> DayCard {
        var details: [ActivityDetail] = []
        do {
            for activity in content.activities where activity.date == day {
                if let detail = try await service.activity(activity.id) {
                    details.append(detail)
                }
            }
        } catch is CancellationError {
            return dayCard ?? .summary(DaySummary(day: day, details: []))
        } catch {
            return .failed(day, ActivityError.message(for: error, doing: "load this day"))
        }
        return .summary(DaySummary(day: day, details: details))
    }

    /// Saves the progression window or grouping, then reloads what depends on it (the scores, the charts and the list).
    func setProgression(windowDays: Int? = nil, groupBy: String? = nil) async {
        do {
            _ = try await service.setProgression(windowDays: windowDays, groupBy: groupBy)
            await load()
        } catch {
            notice = ActivityError.message(for: error, doing: "change the progression")
        }
    }
}
