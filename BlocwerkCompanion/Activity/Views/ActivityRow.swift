import SwiftUI

/// An activity: its date and what was in it, its effort rating if it has one, and how long it took. With `delete`,
/// swiped left it offers its delete, which asks first.
struct ActivityRow: View {
    let activity: ActivitySummary
    let withYear: Bool
    var delete: (() -> Void)?

    var body: some View {
        NavigationLink(value: ActivityRoute.activity(activity.id, day: activity.date)) {
            HStack(spacing: BWSpace.xl) {
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    Text(ActivityFormat.rowDate(activity.date, withYear: withYear))
                        .bwFont(.secondary)
                        .fontWeight(.semibold)
                        .foregroundStyle(.bwTextHeading)
                    Text(ActivityFormat.meta(of: activity))
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                        // The rating's label takes width: a rated row wraps rather than losing the wall's name.
                        .lineLimit(activity.effort.rating == nil ? 1 : 2)
                }
                Spacer(minLength: 0)
                if let rating = activity.effort.rating {
                    BWChip(text: "Effort \(rating)", kind: .info)
                        .accessibilityLabel(EffortScale.spoken(rating))
                }
                Text(ActivityFormat.minutes(Double(activity.durationMinutes)))
                    .bwFont(.secondary)
                    .fontWeight(.semibold)
                    .foregroundStyle(.bwAccent)
            }
            .padding(.vertical, BWSpace.l)
            .padding(.horizontal, BWSpace.xl)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
            .bwShadow(.sm)
        }
        .buttonStyle(.plain)
        .swipeToDelete("Delete activity", confirmation: "Delete this activity and everything logged in it?", perform: delete)
    }
}
