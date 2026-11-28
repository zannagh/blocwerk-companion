import Foundation

/// `GET /api/v1/me/days/{yyyy-MM-dd}`: what was logged on any day, also outside the progression window.
struct DayResponse: Codable, Hashable, Sendable {
    let date: CalendarDay
    let boulders: [BoulderAttemptSummary]
    let hangboard: [HangboardSession]
    let pullups: [PullupSession]
    let sessionDurationMinutes: Int?
}
