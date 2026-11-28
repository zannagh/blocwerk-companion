import SwiftUI

/// The reader's comment while it waits to be sent: its text, "Sending…", and no author yet.
struct PendingCommentRow: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Label("Sending…", systemImage: "arrow.triangle.2.circlepath")
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
            Text(text).bwFont(.body).foregroundStyle(.bwText)
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
        .accessibilityElement(children: .combine)
    }
}
