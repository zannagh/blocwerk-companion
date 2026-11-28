import SwiftUI

/// "Progression": the window and grouping, the three scores and the three charts.
struct ProgressionSection: View {
    let model: ActivityViewModel
    let content: ActivityContent
    let showAll: () -> Void

    @State private var showsInfo = false

    var body: some View {
        let progression = content.progression
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            header(progression)
            ScoreCards(progression: progression, activityCount: content.activities.count, showAll: showAll)
            if let data = model.chartData {
                charts(data)
            }
        }
        .sheet(isPresented: $showsInfo) { ScoreInfoSheet() }
    }

    private func header(_ progression: Progression) -> some View {
        HStack(spacing: BWSpace.m) {
            Text("Progression")
                .bwFont(.sectionTitle)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Button("How is this calculated?", systemImage: "info.circle") { showsInfo = true }
                .buttonStyle(.bwIcon)
            Spacer(minLength: 0)
            // The window and the grouping are the account's settings; the device API cannot change them yet.
            BWChip(text: Self.windowText(progression.windowDays), kind: .info)
            BWChip(text: progression.groupBy, kind: .info)
        }
    }

    private func charts(_ data: ProgressionChartData) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            ProgressionChartView(
                title: "Boulder progression", caption: "rolling 60-day rating · drag axis to zoom",
                points: data.boulderPoints, scale: data.boulderScale, stroke: .bwAccent, showsTrend: true,
                emptyText: "No sends in this window yet.", onScaleStep: { model.widenChart(by: $0) })
            ProgressionChartView(
                title: "Training progression", points: data.trainingPoints, scale: data.trainingScale,
                stroke: .bwSecondaryTint, emptyText: "No training logged in this window yet.")
            ProgressionChartView(
                title: "Volume", caption: "minutes trained", points: data.volumePoints, scale: data.volumeScale,
                stroke: BWDynamicColor(light: 0x2E9E6B, dark: 0x3DDC84).color, showsTrend: true,
                emptyText: "No activity in this window yet.")
        }
    }

    static func windowText(_ days: Int) -> String {
        days == 365 ? "1 year" : "\(days) days"
    }
}
