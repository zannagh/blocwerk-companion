import SwiftUI

/// A line of a day or an activity: a name on the left, small facts on the right; with `onDelete`, swiped left it
/// offers its delete.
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
            }
            .bwFont(.caption)
            .foregroundStyle(.bwTextSecondary)
        }
        .padding(.vertical, BWSpace.s)
        .padding(.horizontal, BWSpace.m)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.sm))
        .swipeToDelete("Delete session", perform: onDelete)
    }
}
