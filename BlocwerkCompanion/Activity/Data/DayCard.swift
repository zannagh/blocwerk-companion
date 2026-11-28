import Foundation

/// What the card under the grid shows for a tapped day.
enum DayCard: Equatable, Sendable {
    case summary(DaySummary)
    /// A day before the progression window: the device API only lists activities inside it.
    case older(CalendarDay)
    case failed(CalendarDay, String)

    var day: CalendarDay {
        switch self {
        case .summary(let summary): summary.day
        case .older(let day): day
        case .failed(let day, _): day
        }
    }
}
