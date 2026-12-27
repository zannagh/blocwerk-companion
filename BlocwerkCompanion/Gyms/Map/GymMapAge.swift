import Foundation

/// How a map says how long ago a section was set, and the colour that gives it.
enum GymMapAge: Equatable, Sendable {
    case fresh, month, older, undated

    /// None without a date; a date still to come counts as today.
    static func days(_ set: CalendarDay?, today: CalendarDay) -> Int? {
        set.map { max(0, Int((today.date.timeIntervalSince($0.date) / 86_400).rounded())) }
    }

    /// Fresh for a week, then a month for four.
    init(days: Int?) {
        guard let days else {
            self = .undated
            return
        }
        self = days <= 7 ? .fresh : days <= 28 ? .month : .older
    }

    /// On a past day's view the words speak from that day: "Set that day", "Set 2 days before".
    static func setAgo(_ days: Int, onPastDay: Bool = false) -> String {
        if onPastDay {
            return days == 0 ? "Set that day" : "Set \(ago(days)) before"
        }
        return days == 0 ? "Set today" : days == 1 ? "Set yesterday" : "Set \(ago(days)) ago"
    }

    /// As a card and the panel's head say it; filtered, "2 of 9 boulders".
    static func meta(_ section: GymSection, lastSet: CalendarDay?, today: CalendarDay, onPastDay: Bool = false, matching: Int? = nil,
        of total: Int = 0
    ) -> String {
        let count = matching.flatMap { total > 0 ? "\($0) of \(SectionSet.count(total))" : nil }
            ?? SectionSet.count(section.boulderCount)
        return days(lastSet, today: today).map { "\(count) · \(setAgo($0, onPastDay: onPastDay))" } ?? count
    }

    private static func ago(_ days: Int) -> String {
        let (number, unit) = days < 14 ? (days, "day")
            : days < 60 ? (Int((Double(days) / 7).rounded()), "week") : (Int((Double(days) / 30).rounded()), "month")
        return number == 1 ? "1 \(unit)" : "\(number) \(unit)s"
    }
}
