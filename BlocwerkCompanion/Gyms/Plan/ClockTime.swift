import Foundation

/// A time of day without a date or a zone, on the gym's clock ("18:00:00").
struct ClockTime: Codable, Hashable, Sendable {
    let hour: Int
    let minute: Int

    init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }

    init?(_ text: String) {
        let parts = text.split(separator: ":").prefix(2).compactMap { Int($0) }
        guard parts.count == 2, (0...23).contains(parts[0]), (0...59).contains(parts[1]) else {
            return nil
        }
        self.init(hour: parts[0], minute: parts[1])
    }

    /// The time of day of `date` on a UTC clock, for a picker set to UTC.
    init(of date: Date) {
        let parts = CalendarDay.calendar.dateComponents([.hour, .minute], from: date)
        self.init(hour: parts.hour ?? 0, minute: parts.minute ?? 0)
    }

    /// On a day without a clock change, for a picker set to UTC.
    var date: Date {
        CalendarDay.calendar.date(from: DateComponents(year: 2001, month: 1, day: 1, hour: hour, minute: minute)) ?? .distantPast
    }

    var text: String {
        String(format: "%02d:%02d:00", hour, minute)
    }

    /// "6 pm", "6:30 pm".
    var said: String {
        ActivityFormat.formatted(date, minute == 0 ? "h a" : "h:mm a", in: .gmt).lowercased()
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let value = ClockTime(text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not a time: \(text)")
        }
        self = value
    }

    func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(text)
    }
}
