import SwiftUI

/// "Progression" of a member: the window and grouping pickers (kept on this screen), the two scores and the boulder
/// and training charts.
struct MemberProgressionSection: View {
    let model: MemberProfileViewModel
    let service: (any ProfileService)?
    let progression: Progression

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xl) {
            HStack(spacing: BWSpace.m) {
                Text("Progression")
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                windowMenu
                groupMenu
            }
            HStack(spacing: BWSpace.xl) {
                ScoreCard(label: "Boulder", value: progression.boulderScore, note: progression.boulderGrade.map { "~\($0)" })
                ScoreCard(label: "Training", value: progression.trainingScore, note: nil)
            }
            if let data = model.chartData {
                ProgressionChartView(
                    title: "Boulder progression", caption: "rolling 60-day rating · drag axis to zoom",
                    points: data.boulderPoints, scale: data.boulderScale, stroke: .bwAccent, showsTrend: true,
                    emptyText: "No sends in this window yet.", onScaleStep: { model.widenChart(by: $0) })
                ProgressionChartView(
                    title: "Training progression", points: data.trainingPoints, scale: data.trainingScale,
                    stroke: .bwSecondaryTint, emptyText: "No training logged in this window yet.")
            }
        }
    }

    private var windowMenu: some View {
        Picker("Window", selection: Binding(
            get: { model.windowDays },
            set: { days in Task { await model.setWindow(days, from: service) } })
        ) {
            ForEach(MemberProfileViewModel.windows, id: \.self) { Text(ProgressionSection.windowText($0)).tag($0) }
        }
        .pickerStyle(.menu)
        .tint(.bwTextHeading)
    }

    private var groupMenu: some View {
        Picker("Group by", selection: Binding(
            get: { model.groupBy },
            set: { grouping in Task { await model.setGroupBy(grouping, from: service) } })
        ) {
            ForEach(MemberProfileViewModel.groupings, id: \.self) { Text($0).tag($0) }
        }
        .pickerStyle(.menu)
        .tint(.bwTextHeading)
    }
}
