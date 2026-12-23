import Foundation

/// The two effort charts' points and axes. A period without a rating has no value, so the line breaks there.
struct EffortChartData: Sendable {
    let statistics: EffortStatistics

    static let averageScale = ChartScale(
        min: 0, max: 10, ticks: [0, 5, 10].map { ChartTick(value: Double($0), label: String($0)) })

    var averagePoints: [ChartPoint] {
        points { period in
            (period.averageEffort, period.averageEffort.map(Self.averageText))
        }
    }

    var loadPoints: [ChartPoint] {
        points { period in
            (period.load.map(Double.init), period.load.map { String($0) })
        }
    }

    var loadScale: ChartScale {
        ProgressionChartData.numericScale(loadPoints) { String(Int($0.rounded())) }
    }

    static func averageText(_ value: Double) -> String {
        String(format: "%.1f", value)
    }

    private func points(_ make: (EffortPeriod) -> (Double?, String?)) -> [ChartPoint] {
        statistics.periods.enumerated().map { index, period in
            let (value, text) = make(period)
            let span = ProgressionChartData.span(from: period.start, to: period.end, groupedBy: statistics.groupBy)
            let rated = "\(period.rated) of \(period.activities) rated"
            let tip = text.map { "\(span) — \($0) (\(rated))" } ?? "\(span) — \(rated)"
            return ChartPoint(index: index, value: value, tip: tip, label: period.label)
        }
    }
}
