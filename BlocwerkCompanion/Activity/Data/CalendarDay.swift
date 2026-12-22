import Foundation

/// A calendar date without a time, as the server writes a `DateOnly` (`2026-11-28`). Days are compared as written,
/// with no time zone: the server sorts climbs into days (in the person's zone, else UTC) and the grid takes them as sent.
struct CalendarDay: Codable, Hashable, Comparable, Sendable {
    let year: Int
    let month: Int
    let day: Int

    init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    init?(_ text: String) {
        let parts = text.prefix(10).split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else {
            return nil
        }
        self.init(year: parts[0], month: parts[1], day: parts[2])
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let value = CalendarDay(text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a date: \(text)")
        }
        self = value
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }

    static func < (lhs: CalendarDay, rhs: CalendarDay) -> Bool {
        (lhs.year, lhs.month, lhs.day) < (rhs.year, rhs.month, rhs.day)
    }

    var text: String {
        String(format: "%04d-%02d-%02d", year, month, day)
    }

    /// Noon UTC of the day, for formatting with a UTC calendar.
    var date: Date {
        Self.calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
    }

    /// 0 for Sunday, as the web grid's columns start.
    var weekday: Int {
        Self.calendar.component(.weekday, from: date) - 1
    }

    func adding(days: Int) -> CalendarDay {
        let moved = Self.calendar.date(byAdding: .day, value: days, to: date) ?? date
        let parts = Self.calendar.dateComponents([.year, .month, .day], from: moved)
        return CalendarDay(year: parts.year ?? year, month: parts.month ?? month, day: parts.day ?? day)
    }

    static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }()

    /// The day it is in `zone`; UTC, unless the instance counts the person's days in another.
    static func today(now: Date = .now, in zone: TimeZone = .gmt) -> CalendarDay {
        var calendar = Self.calendar
        calendar.timeZone = zone
        let parts = calendar.dateComponents([.year, .month, .day], from: now)
        return CalendarDay(year: parts.year ?? 1970, month: parts.month ?? 1, day: parts.day ?? 1)
    }
}
