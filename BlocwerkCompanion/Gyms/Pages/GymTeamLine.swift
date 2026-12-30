import SwiftUI

/// One line of "Run this gym".
struct GymTeamLine: View {
    let icon: String
    let title: String
    var detail: String?
    var count = 0
    /// It opens the browser.
    var leaves = false

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            Image(systemName: icon).foregroundStyle(.bwTextSecondary).frame(width: 24).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).bwFont(.itemName).foregroundStyle(.bwTextHeading)
                if let detail {
                    Text(detail).bwFont(.small).foregroundStyle(.bwTextSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            if count > 0 {
                Text("\(count)")
                    .bwFont(.chip)
                    .foregroundStyle(.bwOnAccent)
                    .padding(.horizontal, BWSpace.m)
                    .padding(.vertical, BWSpace.xxs)
                    .background(.bwAccentFill, in: .capsule)
                    .accessibilityLabel("\(count) open")
            }
            Image(systemName: leaves ? "arrow.up.right" : "chevron.right")
                .foregroundStyle(.bwTextSecondary)
                .accessibilityHidden(true)
        }
        .frame(minHeight: 52)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
