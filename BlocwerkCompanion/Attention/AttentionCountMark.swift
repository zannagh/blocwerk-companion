import SwiftUI

/// The red count, on Profile in the bar and on its row.
struct AttentionCountMark: View {
    let count: Int

    var body: some View {
        Text(AttentionBadge.label(count))
            .font(.system(size: 11, weight: .bold))
            .monospacedDigit()
            .foregroundStyle(.bwOnAccent)
            .padding(.horizontal, 5)
            .frame(minWidth: 17, minHeight: 17)
            .background(.bwAccentFill, in: .capsule)
            .fixedSize()
    }
}
