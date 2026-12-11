import SwiftUI

/// A filter pill of the review: a panel or a group, with how many are still to check ("done" at none).
struct ReviewFilterChip: View {
    let title: String
    let count: String
    let isSelected: Bool
    var needsAttention = false
    let select: () -> Void

    var body: some View {
        Button(action: select) {
            HStack(spacing: BWSpace.xs) {
                Text(title)
                Text(count).opacity(0.75)
            }
            .bwFont(.chip)
            .foregroundStyle(isSelected ? Color.white : needsAttention ? .bwWarningText : .bwTextSecondary)
            .padding(.vertical, 9)
            .padding(.horizontal, BWSpace.l)
            .background(isSelected ? Color.bwSecondaryTint : .bwBgSurface, in: .capsule)
            .overlay { Capsule().strokeBorder(isSelected ? Color.clear : needsAttention ? .bwWarningText : .bwBorder) }
            .frame(minHeight: 44)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
