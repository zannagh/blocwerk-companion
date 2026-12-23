import SwiftUI

/// "Effort" under the progression charts: how many activities are rated, the average effort and the load with their
/// charts, and the question about ratings from Apple Health. Nothing shows when there is nothing to say.
struct EffortStatisticsSection: View {
    let model: EffortStatisticsModel

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if model.hasFailed {
            VStack(alignment: .leading, spacing: BWSpace.m) {
                BWNotice(text: "Your effort could not be read.", kind: .danger)
                Button("Try again") { Task { await model.read() } }
                    .buttonStyle(.bwSecondary)
            }
        } else if let statistics = model.statistics, statistics.isShown {
            VStack(alignment: .leading, spacing: BWSpace.xl) {
                header(statistics)
                if statistics.healthRatingsLeftOut > 0 {
                    EffortRatingsQuestion(model: model, count: statistics.healthRatingsLeftOut)
                }
                if statistics.rated > 0 {
                    figures(statistics)
                    charts(EffortChartData(statistics: statistics))
                }
            }
        }
    }

    private func header(_ statistics: EffortStatistics) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            Text("Effort")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Text(Self.ratedText(statistics))
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
    }

    static func ratedText(_ statistics: EffortStatistics) -> String {
        let others = statistics.rated < statistics.activities ? "The others are left out. " : ""
        return "\(statistics.rated) of \(statistics.activities) rated. \(others)Only you see this."
    }

    /// Side by side, and one under the other at the accessibility text sizes.
    private func figures(_ statistics: EffortStatistics) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: BWSpace.xl))
            : AnyLayout(HStackLayout(spacing: BWSpace.xl))
        return layout {
            if let average = statistics.averageEffort {
                ScoreCard(label: "Average effort", text: EffortChartData.averageText(average), note: "of 10")
            }
            if let load = statistics.load {
                ScoreCard(label: "Load", text: String(load), note: "effort × minutes")
            }
        }
    }

    private func charts(_ data: EffortChartData) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            ProgressionChartView(
                title: "Average effort", caption: "1 to 10", points: data.averagePoints,
                scale: EffortChartData.averageScale, stroke: .bwAccent, emptyText: "Not enough data yet.",
                minimumValues: 1)
            ProgressionChartView(
                title: "Load", caption: "effort × minutes", points: data.loadPoints, scale: data.loadScale,
                stroke: BWDynamicColor(light: 0x2E9E6B, dark: 0x3DDC84).color, emptyText: "Not enough data yet.",
                minimumValues: 1)
        }
    }
}
