import Foundation

/// The dashed macro direction under a chart: a centred moving average over a wider span than the data itself.
enum TrendLine {
    /// Nil when there are fewer than four values to average.
    static func points(for points: [ChartPoint]) -> [ChartPoint]? {
        let present = points.filter { $0.value != nil }
        guard present.count >= 4 else {
            return nil
        }
        let values = present.compactMap(\.value)
        let window = min(max(Int((Double(values.count) * 0.4).rounded()), 3), values.count)
        let half = window / 2
        return present.indices.map { index in
            let low = max(0, index - half)
            let high = min(values.count - 1, index + half)
            let slice = values[low...high]
            return ChartPoint(
                index: present[index].index, value: slice.reduce(0, +) / Double(slice.count), tip: "",
                label: present[index].label)
        }
    }

    /// The run each present point belongs to: a missing bucket splits the line.
    static func runs(of points: [ChartPoint]) -> [(run: Int, point: ChartPoint)] {
        var run = 0
        var result: [(Int, ChartPoint)] = []
        var gap = false
        for point in points {
            if point.value == nil {
                gap = true
                continue
            }
            if gap, !result.isEmpty {
                run += 1
            }
            gap = false
            result.append((run, point))
        }
        return result
    }

    /// Up to five axis labels, evenly spread over the buckets.
    static func axisIndices(count: Int) -> [Int] {
        guard count > 1 else {
            return Array(0..<count)
        }
        let labels = min(5, count)
        return (0..<labels).map { Int((Double($0) * Double(count - 1) / Double(labels - 1)).rounded()) }
    }
}
