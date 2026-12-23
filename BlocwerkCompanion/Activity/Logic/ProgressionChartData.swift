import Foundation

/// The three charts' points and axes from the progression buckets, as the web page builds them.
struct ProgressionChartData: Sendable {
    let progression: Progression
    /// How many grades the boulder axis shows; dragging the axis changes it (3 to 12).
    var gradeSpan = 5

    static let spanRange = 3...12

    var boulderPoints: [ChartPoint] {
        points { bucket in
            if let score = bucket.boulderScore {
                return (score, "\(range(of: bucket)) — \(Int(score.rounded())) / \(bucket.boulderGrade ?? "")")
            }
            return (nil, "\(range(of: bucket)) — no sends")
        }
    }

    var trainingPoints: [ChartPoint] {
        points { bucket in
            if let score = bucket.trainingScore {
                return (score, "\(range(of: bucket)) — \(Int(score.rounded()))")
            }
            return (nil, "\(range(of: bucket)) — no training")
        }
    }

    var volumePoints: [ChartPoint] {
        points { ($0.volumeMinutes, "\(range(of: $0)) — \(ActivityFormat.minutes($0.volumeMinutes))") }
    }

    /// At least `gradeSpan` grades centred on the current rating, always keeping the data in view.
    var boulderScale: ChartScale {
        let sorted = GradeScoring.allScores
        guard !sorted.isEmpty else {
            return .empty
        }
        let values = progression.buckets.compactMap(\.boulderScore)
        let centre = progression.boulderScore > 0
            ? progression.boulderScore
            : (values.isEmpty ? Double(sorted[sorted.count / 2].score) : values.reduce(0, +) / Double(values.count))
        let nearest = sorted.indices.min { abs(Double(sorted[$0].score) - centre) < abs(Double(sorted[$1].score) - centre) } ?? 0
        let span = Swift.min(Swift.max(gradeSpan, Self.spanRange.lowerBound), sorted.count)
        let low = Swift.min(Swift.max(nearest - span / 2, 0), Swift.max(0, sorted.count - span))
        let high = Swift.min(sorted.count - 1, low + span - 1)
        var lower = Double(sorted[low].score)
        var upper = Double(sorted[high].score)
        if let dataMin = values.min(), let dataMax = values.max() {
            lower = Swift.min(lower, dataMin)
            upper = Swift.max(upper, dataMax)
        }
        var pad = (upper - lower) * 0.08
        if pad <= 0 {
            pad = 100
        }
        lower -= pad
        upper += pad
        let ticks = sorted.filter { Double($0.score) >= lower && Double($0.score) <= upper }
            .map { ChartTick(value: Double($0.score), label: $0.grade) }
        return ChartScale(min: lower, max: upper, ticks: ticks)
    }

    var trainingScale: ChartScale {
        Self.numericScale(trainingPoints) { String(Int($0.rounded())) }
    }

    var volumeScale: ChartScale {
        Self.numericScale(volumePoints, format: ActivityFormat.minutes)
    }

    /// Low, middle and high of the data, from zero up.
    static func numericScale(_ points: [ChartPoint], format: (Double) -> String) -> ChartScale {
        let values = points.compactMap(\.value)
        guard let top = values.max() else {
            return .empty
        }
        let low = Swift.min(0, values.min() ?? 0)
        let high = top <= low ? low + 1 : top
        let middle = (low + high) / 2
        return ChartScale(
            min: low, max: high,
            ticks: [low, middle, high].map { ChartTick(value: $0, label: format($0)) })
    }

    private func points(_ make: (ProgressionBucket) -> (Double?, String)) -> [ChartPoint] {
        progression.buckets.enumerated().map { index, bucket in
            let (value, tip) = make(bucket)
            return ChartPoint(index: index, value: value, tip: tip, label: bucket.label)
        }
    }

    private func range(of bucket: ProgressionBucket) -> String {
        Self.span(from: bucket.start, to: bucket.end, groupedBy: progression.groupBy)
    }

    /// How a tooltip names a day, week or month.
    static func span(from first: CalendarDay, to last: CalendarDay, groupedBy groupBy: String) -> String {
        let start = first.date
        switch groupBy {
        case "Day": return ActivityFormat.formatted(start, "dd.MM.yyyy", in: .gmt)
        case "Month": return ActivityFormat.formatted(start, "MMM yyyy", in: .gmt)
        default:
            return ActivityFormat.formatted(start, "dd.MM", in: .gmt) + "–"
                + ActivityFormat.formatted(last.date, "dd.MM.yyyy", in: .gmt)
        }
    }
}
