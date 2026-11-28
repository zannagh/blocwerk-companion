import Foundation

/// One bar or point of the progression charts: a day, week or month.
struct ProgressionBucket: Codable, Hashable, Sendable {
    let start: CalendarDay
    let end: CalendarDay
    let label: String
    let boulderScore: Double?
    let boulderGrade: String?
    let trainingScore: Double?
    let volumeMinutes: Double
}
