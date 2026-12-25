import SwiftUI
import Testing
import UIKit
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

    @Test(arguments: DynamicTypeSize.allCases)
    func noMonthNameRunsIntoTheNext(_ size: DynamicTypeSize) {
        let traits = UITraitCollection(preferredContentSizeCategory: UIContentSizeCategory(size))
        let font = BWFontFactory.font(for: .caption, traits: traits)
        for year in 2024...2030 {
            let labels = ContributionGrid(year: year, days: []).monthLabels(at: size)
            for (label, next) in zip(labels, labels.dropFirst()) {
                let width = (label.name as NSString).size(withAttributes: [.font: font]).width
                let room = CGFloat(next.column - label.column) * ContributionGridSection.step
                #expect(width < room, "\(label.name) \(year) is \(width) wide and has \(room)")
            }
        }
    }

    @Test func everyMonthIsNamedAtTheUsualSizes() {
        let grid = ContributionGrid(year: 2026, days: [])
        #expect(grid.monthLabels(at: .large) == grid.monthLabels)
        #expect(grid.monthLabels(at: .accessibility5).map(\.month) == [1, 3, 5, 7, 9, 11])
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
