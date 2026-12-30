import Foundation

/// A day as long after a section's last reset as the time before; never set by itself.
struct ResetSuggestion: Codable, Equatable, Sendable {
    let day: CalendarDay
    /// The weeks between the last two resets.
    let weeks: Int
}
