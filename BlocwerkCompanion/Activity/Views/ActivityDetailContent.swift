import SwiftUI

struct ActivityDetailContent: View {
    let detail: ActivityDetail
    /// The day the list showed; the title falls back to the start time's day.
    var day: CalendarDay?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xxl) {
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(title)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                Text(subtitle)
                    .bwFont(.secondary)
                    .foregroundStyle(.bwTextSecondary)
            }
            durationCard
            if detail.isEmpty {
                Text("No items recorded for this activity.")
                    .bwFont(.small)
                    .foregroundStyle(.bwTextSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(BWSpace.xl)
            } else {
                SummaryGroups(boulders: detail.boulders, hangboard: detail.hangboard, pullups: detail.pullups)
            }
        }
    }

    private var title: String {
        day.map(ActivityFormat.dayTitle) ?? ActivityFormat.formatted(detail.startedAt, "EEEE, MMM d", in: .gmt)
    }

    private var subtitle: String {
        "Started " + ActivityFormat.formatted(detail.startedAt, "HH:mm") + (detail.wallName.map { " · \($0)" } ?? "")
    }

    private var durationCard: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text("Duration").bwFont(.overline).foregroundStyle(.bwTextSecondary)
            Text(ActivityFormat.minutes(Double(detail.durationMinutes)))
                .bwFont(.stat)
                .foregroundStyle(.bwTextHeading)
            if !detail.durationIsManual {
                Text("auto-estimated from the span of logged items")
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
        }
        .bwCard(padding: BWSpace.xxl)
    }
}
