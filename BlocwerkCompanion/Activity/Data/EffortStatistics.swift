import Foundation

/// `GET /api/v1/me/effort-statistics`: the person's own average effort and load under the progression's window and
/// grouping. It can hold ratings from Apple Health, so it is read for the screen and never stored.
struct EffortStatistics: Decodable, Hashable, Sendable {
    /// `Day`, `Week` or `Month`.
    let groupBy: String
    /// Both nil when nothing is rated.
    let averageEffort: Double?
    let load: Int?
    let rated: Int
    let activities: Int
    /// Ratings from Apple Health that wait for a yes.
    let healthRatingsLeftOut: Int
    let periods: [EffortPeriod]

    /// Nothing to say without an activity, or with nothing rated and nothing waiting.
    var isShown: Bool {
        activities > 0 && rated + healthRatingsLeftOut > 0
    }
}
