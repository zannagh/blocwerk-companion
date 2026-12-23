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
            EffortStatisticsSection(model: model.effort)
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
            // The window and the grouping are the account's settings, saved on the instance.
            Picker("Window", selection: Binding(
                get: { progression.windowDays },
                set: { days in Task { await model.setProgression(windowDays: days) } })
            ) {
                ForEach(Self.windows(including: progression.windowDays), id: \.self) { Text(Self.windowText($0)).tag($0) }
            }
            .pickerStyle(.menu)
            .tint(.bwTextHeading)
            .fixedSize()
            Picker("Group by", selection: Binding(
                get: { progression.groupBy },
                set: { grouping in Task { await model.setProgression(groupBy: grouping) } })
            ) {
                ForEach(MemberProfileViewModel.groupings, id: \.self) { Text($0).tag($0) }
            }
            .pickerStyle(.menu)
            .tint(.bwTextHeading)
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

    /// The web's windows, plus the saved one when it is something else.
    static func windows(including saved: Int) -> [Int] {
        MemberProfileViewModel.windows.contains(saved) ? MemberProfileViewModel.windows : (MemberProfileViewModel.windows + [saved]).sorted()
    }

    static func windowText(_ days: Int) -> String {
        days == 365 ? "1 year" : "\(days) days"
    }
}
