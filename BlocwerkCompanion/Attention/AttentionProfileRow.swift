import SwiftUI

/// "Needs your attention", under the name on every tab of Profile. Nothing on an instance without it.
struct AttentionProfileRow: View {
    @Environment(AttentionBadge.self) private var badge
    @Environment(ProfileNavigator.self) private var navigator

    var body: some View {
        if let count = badge.count {
            Button { navigator.showsAttention = true } label: {
                HStack(spacing: BWSpace.m) {
                    VStack(alignment: .leading, spacing: BWSpace.xs) {
                        Text("Needs your attention")
                            .bwFont(.button)
                            .foregroundStyle(.bwTextHeading)
                        Text(count == 0 ? "Nothing waits for you" : "Requests, reports, updates and grades")
                            .bwFont(.small)
                            .foregroundStyle(.bwTextSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    if count > 0 {
                        AttentionCountMark(count: count)
                    }
                    Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
                }
                .contentShape(.rect)
                .bwCard(padding: BWSpace.xl)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                count == 0 ? "Needs your attention, nothing waits for you" : "Needs your attention, \(count) waiting")
            .accessibilityIdentifier("attentionRow")
        }
    }
}
