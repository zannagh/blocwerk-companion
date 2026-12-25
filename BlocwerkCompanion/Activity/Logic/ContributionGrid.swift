import Foundation
import SwiftUI

/// One year of the activity grid as the web draws it: Sunday-first week columns, padded back to the Sunday on or
/// before 1 January and on to the Saturday on or after 31 December, so it is a whole number of weeks.
struct ContributionGrid: Equatable, Sendable {
    let year: Int
    /// Seven days per column, Sunday first.
    let columns: [[DayActivity]]

    init(year: Int, days: [DayActivity]) {
        self.year = year
        let intensities = Dictionary(days.map { ($0.date, $0.intensity) }, uniquingKeysWith: { first, _ in first })
        let jan1 = CalendarDay(year: year, month: 1, day: 1)
        let dec31 = CalendarDay(year: year, month: 12, day: 31)
        let start = jan1.adding(days: -jan1.weekday)
        let end = dec31.adding(days: 6 - dec31.weekday)
        let count = Int((end.date.timeIntervalSince(start.date) / 86_400).rounded()) + 1
        let cells = (0..<count).map { offset -> DayActivity in
            let day = start.adding(days: offset)
            return DayActivity(date: day, intensity: intensities[day] ?? 0)
        }
        columns = stride(from: 0, to: cells.count, by: 7).map { Array(cells[$0..<min($0 + 7, cells.count)]) }
    }

    /// The years that have activity, newest first; this year alone when there is none.
    static func years(in days: [DayActivity], today: CalendarDay) -> [Int] {
        let years = Set(days.filter { $0.intensity > 0 }.map(\.date.year))
        return years.isEmpty ? [today.year] : years.sorted(by: >)
    }

    /// The web opens on this year when it has activity, else on the latest year that has.
    static func initialYear(of years: [Int], today: CalendarDay) -> Int {
        years.contains(today.year) ? today.year : (years.max() ?? today.year)
    }

    /// A month's label sits over its first column, and only when the month owns at least two columns, so the
    /// stub columns of the neighbouring year are never labelled.
    var monthLabels: [MonthLabel] {
        let minimumColumns = 2
        var labels: [MonthLabel] = []
        var runMonth: Int?
        var runStart = 0
        for week in 0...columns.count {
            let month = week < columns.count ? columns[week].first?.date.month : nil
            if month == runMonth {
                continue
            }
            if let runMonth, week - runStart >= minimumColumns {
                labels.append(MonthLabel(month: runMonth, column: runStart))
            }
            guard let month else {
                break
            }
            runMonth = month
            runStart = week
        }
        return labels
    }

    /// The names that fit: the squares keep their size, so large names have room for every second month only.
    func monthLabels(at textSize: DynamicTypeSize) -> [MonthLabel] {
        let every = textSize >= .accessibility2 ? 2 : 1
        return monthLabels.enumerated().filter { $0.offset.isMultiple(of: every) }.map(\.element)
    }
}
