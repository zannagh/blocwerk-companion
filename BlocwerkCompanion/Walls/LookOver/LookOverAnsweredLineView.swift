import SwiftUI

/// An answered finding, where it stood: greyed pictures, how it was answered, and Undo while the server takes it back.
struct LookOverAnsweredLineView: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?
    let undo: () -> Void

    var body: some View {
        AdaptiveRow {
            LookOverThumbnails(finding: finding, wallId: wallId, client: client)
                .opacity(0.6)
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Label(LookOverCardCopy.answer(finding), systemImage: "checkmark")
                    .bwFont(.button).foregroundStyle(.bwSuccessText)
                Text(who).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            if finding.details.canUndo {
                Button("Undo", action: undo)
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
                    .accessibilityHint(LookOverCardCopy.holdLabel(finding))
            }
        }
    }

    private var who: String {
        let hold = LookOverCardCopy.holdLabel(finding)
        return finding.status == 3 ? hold : finding.details.answeredBy.map { "\(hold) · \($0)" } ?? hold
    }
}
