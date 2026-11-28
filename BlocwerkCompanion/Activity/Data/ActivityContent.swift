import Foundation

/// Everything the Activity page shows once it has loaded.
struct ActivityContent: Equatable, Sendable {
    var grid: [DayActivity]
    var progression: Progression
    var activities: [ActivitySummary]
    var session: ClimbingSession?
}
