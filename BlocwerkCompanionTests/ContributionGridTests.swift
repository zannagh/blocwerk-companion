import Testing
@testable import Blocwerk

struct ContributionGridTests {
    @Test func padsToWholeSundayFirstWeeks() {
        let grid = ContributionGrid(year: 2026, days: [])
        // 1 January 2026 is a Thursday; 31 December is a Thursday: the grid runs 28 Dec 2025 to 2 Jan 2027.
        #expect(grid.columns.first?.first?.date == CalendarDay(year: 2025, month: 12, day: 28))
        #expect(grid.columns.last?.last?.date == CalendarDay(year: 2027, month: 1, day: 2))
        #expect(grid.columns.allSatisfy { $0.count == 7 })
        #expect(grid.columns.count == 53)
        #expect(grid.columns.allSatisfy { $0.first?.date.weekday == 0 })
    }

    @Test func fillsIntensitiesByDate() {
        let day = CalendarDay(year: 2026, month: 3, day: 14)
        let grid = ContributionGrid(year: 2026, days: [DayActivity(date: day, intensity: 3)])
        let cells = grid.columns.flatMap { $0 }
        #expect(cells.first { $0.date == day }?.intensity == 3)
        #expect(cells.filter { $0.intensity > 0 }.count == 1)
    }

    @Test func labelsOnlyMonthsThatOwnTwoColumns() {
        let labels = ContributionGrid(year: 2026, days: []).monthLabels
        #expect(labels.count == 12)
        // The first column is mostly December of the year before; it carries no label.
        #expect(labels.first == MonthLabel(month: 1, column: 1))
        #expect(labels.first?.name == "Jan")
        #expect(labels.map(\.column) == labels.map(\.column).sorted())
    }

    @Test func yearsWithActivityNewestFirst() {
        let days = [
            DayActivity(date: CalendarDay(year: 2024, month: 5, day: 1), intensity: 2),
            DayActivity(date: CalendarDay(year: 2025, month: 5, day: 1), intensity: 1),
            DayActivity(date: CalendarDay(year: 2026, month: 5, day: 1), intensity: 0),
        ]
        let today = CalendarDay(year: 2026, month: 11, day: 28)
        let years = ContributionGrid.years(in: days, today: today)
        #expect(years == [2025, 2024])
        #expect(ContributionGrid.initialYear(of: years, today: today) == 2025)
        #expect(ContributionGrid.years(in: [], today: today) == [2026])
    }
}
