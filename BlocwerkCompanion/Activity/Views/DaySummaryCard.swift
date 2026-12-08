import SwiftUI

/// What was logged on the tapped day, with its length, a close button and a swipe to delete on each training
/// session. A day before the progression window, or one that could not be loaded, says so instead of "No activity".
struct DaySummaryCard: View {
    let model: ActivityViewModel
    let card: DayCard

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            switch card {
            case .summary(let summary): summaryBody(summary)
            case .older: OlderDayNotice()
            case .failed(_, let message): BWNotice(text: message, kind: .danger)
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }

    private var header: some View {
        HStack(spacing: BWSpace.m) {
            Text(ActivityFormat.dayTitle(card.day))
                .bwFont(.itemName)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            if case .summary(let summary) = card, let minutes = summary.durationMinutes {
                BWBadge(text: ActivityFormat.minutes(Double(minutes)), kind: .info)
            }
            Button("Close", systemImage: "xmark") { model.closeDay() }
                .labelStyle(.iconOnly)
                .foregroundStyle(.bwTextSecondary)
                .padding(BWSpace.xs)
        }
    }

    @ViewBuilder
    private func summaryBody(_ summary: DaySummary) -> some View {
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
}
