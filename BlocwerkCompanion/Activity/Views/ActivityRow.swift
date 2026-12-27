import SwiftUI

/// An activity: its date and what was in it, its effort rating if it has one, and how long it took. With `delete`,
/// swiped left it offers its delete, which asks first.
struct ActivityRow: View {
    let activity: ActivitySummary
    let withYear: Bool
    var delete: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric(relativeTo: .caption) private var starSize: CGFloat = 12

    var body: some View {
        NavigationLink(value: ActivityRoute.activity(activity.id, day: activity.date)) {
            layout {
                VStack(alignment: .leading, spacing: BWSpace.xxs) {
                    Text(ActivityFormat.rowDate(activity.date, withYear: withYear))
                        .bwFont(.secondary)
                        .fontWeight(.semibold)
                        .foregroundStyle(.bwTextHeading)
                    Text(ActivityFormat.meta(of: activity))
                        .bwFont(.caption)
                        .foregroundStyle(.bwTextSecondary)
                        // The rating's label takes width: a rated row wraps rather than losing the wall's name.
                        .lineLimit(textSize.isAccessibilitySize ? nil : activity.effort.rating == nil ? 1 : 2)
                    if let count = activity.sessionRating.rating {
                        stars(count)
                    }
                }
                if !textSize.isAccessibilitySize {
                    Spacer(minLength: 0)
                }
                if let rating = activity.effort.rating {
                    BWChip(text: "Effort \(EffortScale.title(rating))", kind: .info)
                        .accessibilityLabel(EffortScale.spoken(rating))
                }
                Text(ActivityFormat.minutes(Double(activity.durationMinutes)))
                    .bwFont(.secondary)
                    .fontWeight(.semibold)
                    .foregroundStyle(.bwAccent)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, BWSpace.l)
            .padding(.horizontal, BWSpace.xl)
            .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
            .bwShadow(.sm)
        }
        .buttonStyle(.plain)
        .swipeToDelete("Delete activity", confirmation: "Delete this activity and everything logged in it?", perform: delete)
    }

    /// Beside each other; at large text the effort and the length stand under the date, which keeps its width.
    private var layout: AnyLayout {
        textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: BWSpace.s))
            : AnyLayout(HStackLayout(spacing: BWSpace.xl))
    }

    /// The session's stars, read only, as the web's row shows them.
    private func stars(_ count: Int) -> some View {
        HStack(spacing: BWSpace.xxs) {
            ForEach(SessionRating.range, id: \.self) { value in
                Image(systemName: value <= count ? "star.fill" : "star")
                    .font(.system(size: starSize))
                    .foregroundStyle(value <= count ? Color.bwStarGold : .bwStarOff)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("Rated \(count) of \(SessionRating.range.upperBound)")
    }
}
