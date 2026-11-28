import Foundation

/// The card under the grid for a tapped day: what was logged on it, joined from that day's activities.
struct DaySummary: Equatable, Sendable {
    let day: CalendarDay
    let durationMinutes: Int?
    let boulders: [BoulderAttemptSummary]
    let hangboard: [HangboardSession]
    let pullups: [PullupSession]

    var isEmpty: Bool {
        boulders.isEmpty && hangboard.isEmpty && pullups.isEmpty
    }

    init(day: CalendarDay, details: [ActivityDetail]) {
        self.day = day
        let minutes = details.map(\.durationMinutes).reduce(0, +)
        durationMinutes = minutes > 0 ? minutes : nil
        boulders = details.flatMap(\.boulders)
        hangboard = details.flatMap(\.hangboard)
        pullups = details.flatMap(\.pullups)
    }
}
