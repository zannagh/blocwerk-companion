import Foundation

/// One day, week or month of the effort statistics; no average and no load without a rating.
struct EffortPeriod: Decodable, Hashable, Sendable {
    let start: CalendarDay
    let end: CalendarDay
    let label: String
    let averageEffort: Double?
    let load: Int?
    let rated: Int
    let activities: Int
}
