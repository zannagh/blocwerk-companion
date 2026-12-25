import SwiftUI

/// Below the photo: the two answers that need no tap on it. The removal is asked first.
struct LookOverPhotoAnswers: View {
    let finding: LookOverFinding
    let isPending: Bool
    let answer: (LookOverAnswerKind) -> Void

    @State private var asksRemoval = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            AdaptiveRow {
                button(.settle)
                button(.removeHold)
            }
            if let note {
                Text(note).bwFont(.caption).foregroundStyle(.bwTextSecondary)
            }
        }
        .padding(BWSpace.xl)
        .confirmationDialog(LookOverCardCopy.button(finding, .removeHold), isPresented: $asksRemoval, titleVisibility: .visible) {
            Button(LookOverCardCopy.button(finding, .removeHold), role: .destructive) { answer(.removeHold) }
        } message: {
            Text(LookOverCardCopy.question(finding, .removeHold))
        }
    }

    private func button(_ kind: LookOverAnswerKind) -> some View {
        Button {
            if kind.asksFirst {
                asksRemoval = true
            } else {
                answer(kind)
            }
        } label: {
            Text(LookOverCardCopy.button(finding, kind)).multilineTextAlignment(.center)
        }
        .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
        .accessibilityIdentifier("photo-\(kind.name)")
    }

    /// The line under the answers, of the two that are offered here.
    private var note: String? {
        var offered = finding
        offered.details.answers.removeAll { $0 != .settle && $0 != .removeHold }
        return LookOverCardCopy.finalNote(offered, isPending: isPending)
    }
}
