import SwiftUI

/// On the card of a training photo's hold: the question and "Right", or "Not sure after all".
struct HoldRightRow: View {
    let hold: EditedHold
    let session: HoldEditorSession

    var body: some View {
        if session.asksIfRight(hold) {
            VStack(alignment: .leading, spacing: BWSpace.s) {
                Text(TrainingText.rightQuestion).bwFont(.small).foregroundStyle(.bwText)
                Button("Right") { Task { await session.answerRight(hold.id, true) } }
                    .buttonStyle(BWPrimaryButtonStyle(fullWidth: true))
                    .disabled(session.isLocked)
            }
        } else if session.offersTakeBack(hold) {
            Button("Not sure after all") { Task { await session.answerRight(hold.id, false) } }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
                .disabled(session.isLocked)
        }
    }
}
