import Foundation

/// A page pushed on the Activity tab.
enum ActivityRoute: Hashable {
    /// The day is the one the grid and the list show for it (the server's UTC day), so every screen names the same day.
    case activity(UUID, day: CalendarDay?)
    case hangboard
    case pullups
}
