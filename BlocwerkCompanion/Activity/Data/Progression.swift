import Foundation

/// `GET /api/v1/me/progression`: the rolling scores and the buckets for the charts, in the user's saved window.
struct Progression: Codable, Hashable, Equatable, Sendable {
    let boulderScore: Double
    let boulderGrade: String?
    let trainingScore: Double
    let windowDays: Int
    /// `Day`, `Week` or `Month`.
    let groupBy: String
    let buckets: [ProgressionBucket]
}
