import SwiftUI

/// A line of a day or an activity: a name on the left, small facts and an optional delete on the right.
struct SummaryRow<Meta: View>: View {
    let name: String
    var onDelete: (() -> Void)?
    @ViewBuilder var meta: Meta

    var body: some View {
        HStack(spacing: BWSpace.m) {
            Text(name)
                .bwFont(.small)
                .foregroundStyle(.bwText)
            Spacer(minLength: BWSpace.m)
            HStack(spacing: BWSpace.s) {
                meta
                if let onDelete {
                    Button("Delete session", systemImage: "xmark", action: onDelete)
                        .labelStyle(.iconOnly)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(.bwTextSecondary)
                        .padding(BWSpace.xs)
                        .contentShape(.rect)
                }
            }
            .bwFont(.caption)
            .foregroundStyle(.bwTextSecondary)
        }
        .padding(.vertical, BWSpace.s)
        .padding(.horizontal, BWSpace.m)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.sm))
    }
}
