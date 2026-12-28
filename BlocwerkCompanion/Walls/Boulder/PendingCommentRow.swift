import SwiftUI

/// The reader's comment while it waits to be sent: its text, "Waiting to send", and no author yet.
struct PendingCommentRow: View {
    let text: String
    /// The instance wants the community rules agreed first: the comment is kept and goes once they are.
    var waitsForRules = false

    @Environment(AuthStore.self) private var auth

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            if waitsForRules {
                Label("Waits for the community rules", systemImage: "checkmark.seal")
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
                Button("Read and agree") { Task { await auth.reopenTerms() } }
                    .bwFont(.small)
                    .foregroundStyle(.bwAccent)
            } else {
                Label("Waiting to send", systemImage: "arrow.triangle.2.circlepath")
                    .bwFont(.caption)
                    .foregroundStyle(.bwTextSecondary)
            }
            Text(text).bwFont(.body).foregroundStyle(.bwText)
        }
        .padding(BWSpace.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.card))
        .overlay {
            RoundedRectangle(cornerRadius: BWRadius.card).strokeBorder(.bwBorder, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
        .accessibilityElement(children: .contain)
    }
}
