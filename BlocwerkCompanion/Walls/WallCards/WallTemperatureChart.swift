import Charts
import SwiftUI

/// The temperature chart: one series per run of buckets without a gap, so a missing bucket breaks the line.
struct WallTemperatureChart: View {
    let reading: WallTemperature

    var body: some View {
        Chart {
            ForEach(Array(runs.enumerated()), id: \.offset) { index, run in
                ForEach(run, id: \.bucketStart) { bucket in
                    AreaMark(
                        x: .value("Time", bucket.bucketStart), yStart: .value("Min", bucket.minCelsius),
                        yEnd: .value("Max", bucket.maxCelsius), series: .value("Run", index))
                        .foregroundStyle(Color(red: 0.18, green: 0.62, blue: 0.42).opacity(0.18))
                    LineMark(x: .value("Time", bucket.bucketStart), y: .value("°C", bucket.averageCelsius), series: .value("Run", index))
                        .foregroundStyle(Color(red: 0.18, green: 0.62, blue: 0.42))
                }
            }
        }
        .chartYScale(domain: .automatic(includesZero: false))
        .accessibilityLabel("Temperature over the chosen window")
    }

    /// Buckets split where the next one does not follow straight on.
    var runs: [[WallTemperatureBucket]] {
        let step = Double(max(reading.bucketSeconds, 1))
        var result: [[WallTemperatureBucket]] = []
        for bucket in reading.buckets.sorted(by: { $0.bucketStart < $1.bucketStart }) {
            if let last = result.last?.last, bucket.bucketStart.timeIntervalSince(last.bucketStart) <= step * 1.5 {
                result[result.count - 1].append(bucket)
            } else {
                result.append([bucket])
            }
        }
        return result
    }
}
