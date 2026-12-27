import Foundation

/// How a past session is named: "Thu 24 Dec", "14:21 – 15:51", "1h 30m", on the phone's calendar and clock.
extension ClimbingSession {
    /// "Thu 24 Dec".
    var shortDay: String {
        ActivityFormat.formatted(startedAt, "EEE d MMM")
    }

    /// "Thursday 24 December", as the instance names it in a sentence.
    var longDay: String {
        ActivityFormat.formatted(startedAt, "EEEE d MMMM")
    }

    /// "14:21 – 15:51"; the start alone without an end.
    var timeRange: String {
        let start = ActivityFormat.formatted(startedAt, "HH:mm")
        return endedAt.map { start + " – " + ActivityFormat.formatted($0, "HH:mm") } ?? start
    }

    /// "Blockhaus · 1h 30m".
    var placeAndLength: String {
        let length = endedAt.map { ActivityFormat.minutes($0.timeIntervalSince(startedAt) / 60) }
        return [placeName, length].compactMap { $0 }.joined(separator: " · ")
    }
}
