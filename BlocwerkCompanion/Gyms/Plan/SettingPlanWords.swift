import Foundation

/// How the pages say a setting plan, in the web pages' words.
enum SettingPlanWords {
    /// "Sat 26 Dec".
    static func day(_ day: CalendarDay) -> String {
        ActivityFormat.formatted(day.date, "EEE d MMM", in: .gmt)
    }

    /// The one line with the day alone: "New boulders on 14 January".
    static func newOn(_ day: CalendarDay) -> String {
        "New boulders on \(ActivityFormat.formatted(day.date, "d MMMM", in: .gmt))"
    }

    /// "new boulders usually from 6 pm".
    static func from(_ time: ClockTime) -> String {
        "new boulders usually from \(time.said)"
    }

    static func sections(_ count: Int) -> String {
        count == 1 ? "1 section" : "\(count) sections"
    }

    static func weeks(_ count: Int) -> String {
        count == 1 ? "1 week" : "\(count) weeks"
    }
}
