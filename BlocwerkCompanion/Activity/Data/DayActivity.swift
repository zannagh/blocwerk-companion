import Foundation

/// One cell of the activity grid: a day and its 0 to 4 intensity.
struct DayActivity: Codable, Hashable, Sendable {
    let date: CalendarDay
    let intensity: Int
}
