import Charts
import SwiftUI

/// The web's "Temperature" card: the latest reading and a chart of the chosen window (24h, 7d, 30d, 1y, All), the
/// average with its min–max band, a gap where a bucket had no readings.
struct WallTemperatureCard: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var source
    @State private var range = WallTemperatureRange.day
    @State private var reading: WallTemperature?
    @State private var failed = false

    var body: some View {
        BWCard(title: "Temperature") {
            Picker("Window", selection: $range) {
                ForEach(WallTemperatureRange.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            if let reading {
                content(reading)
            } else if failed {
                Text("The temperature is not available.").bwFont(.small).foregroundStyle(.bwTextSecondary)
            } else {
                BWLoadingText()
            }
        }
        .task(id: "\(source?.cacheIdentity ?? "")|\(range.rawValue)") {
            guard let source else {
                return
            }
            reading = try? await WallCards.service(for: source).temperature(wallId, range: range)
            failed = reading == nil
        }
    }

    @ViewBuilder
    private func content(_ reading: WallTemperature) -> some View {
        if let latest = reading.latestCelsius {
            HStack(alignment: .firstTextBaseline, spacing: BWSpace.m) {
                Text(latest.formatted(.number.precision(.fractionLength(1))) + " °C").bwFont(.sectionTitle)
                if let at = reading.latestAt {
                    Text("latest · \(RelativeTime.text(at))").bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
        } else {
            Text("No sensor has posted a reading for this wall yet.").bwFont(.small).foregroundStyle(.bwTextSecondary)
        }
        if reading.buckets.isEmpty {
            Text("No readings in this window.").bwFont(.small).foregroundStyle(.bwTextSecondary)
        } else {
            WallTemperatureChart(reading: reading).frame(height: 180)
        }
    }
}
