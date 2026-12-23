import Foundation

extension FixtureActivityService {
    /// Sample effort over the sample progression, with periods without a rating and two ratings from Apple Health.
    func effortStatistics() async throws -> EffortStatistics? {
        let periods = ActivityFixtures.progression(now: now).buckets.enumerated().map { index, bucket in
            let average: Double? = index % 4 == 2 ? nil : 5 + Double(index % 3)
            return EffortPeriod(
                start: bucket.start, end: bucket.end, label: bucket.label, averageEffort: average,
                load: average.map { Int($0 * 90) }, rated: average == nil ? 0 : 1, activities: 1)
        }
        return EffortStatistics(
            groupBy: "Week", averageEffort: 5.9, load: periods.compactMap(\.load).reduce(0, +),
            rated: periods.filter { $0.rated > 0 }.count, activities: periods.count, healthRatingsLeftOut: 2,
            periods: periods)
    }

    func countHealthRatings() async throws {}
}
