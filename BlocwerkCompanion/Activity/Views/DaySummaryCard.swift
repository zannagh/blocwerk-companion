import SwiftUI

/// What was logged on the tapped day, with its length, a close button and a delete on each training session.
struct DaySummaryCard: View {
    let model: ActivityViewModel
    let summary: DaySummary

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: BWSpace.m) {
                Text(ActivityFormat.dayTitle(summary.day))
                    .bwFont(.itemName)
                    .foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                if let minutes = summary.durationMinutes {
                    BWBadge(text: ActivityFormat.minutes(Double(minutes)), kind: .info)
                }
                Button("Close", systemImage: "xmark") { model.closeDay() }
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.bwTextSecondary)
                    .padding(BWSpace.xs)
            }
            if summary.isEmpty {
                Text("No activity on this day.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            } else {
                SummaryGroups(
                    boulders: summary.boulders, hangboard: summary.hangboard, pullups: summary.pullups,
                    deleteHangboard: { id in Task { await model.deleteHangboard(id) } },
                    deletePullups: { id in Task { await model.deletePullups(id) } })
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }
}
