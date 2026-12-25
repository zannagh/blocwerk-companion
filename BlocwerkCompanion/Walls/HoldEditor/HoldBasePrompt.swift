import SwiftUI

/// In the card's place while the picked hold waits for the one it sits on, so that the photo is free for the tap.
struct HoldBasePrompt: View {
    let session: HoldEditorSession

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: BWSpace.l) {
                words
                Spacer(minLength: 0)
                Button("Cancel") { session.cancelBasePick() }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            VStack(alignment: .leading, spacing: BWSpace.m) {
                words
                Button("Cancel") { session.cancelBasePick() }
                    .buttonStyle(BWSecondaryButtonStyle(fullWidth: true))
            }
        }
    }

    private var words: some View {
        Text(session.basePickRefusal ?? HoldEditorText.basePrompt)
            .bwFont(.secondary)
            .foregroundStyle(.bwTextHeading)
    }
}
