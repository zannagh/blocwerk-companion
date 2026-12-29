import SwiftUI

/// In the card's place while the picked hold waits for a direction, so that the photo is free for the finger.
struct HoldDirectionPrompt: View {
    let session: HoldEditorSession
    let direction: HoldDirection

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            Text(direction == .pull ? HoldEditorText.pullPrompt : HoldEditorText.squeezePrompt)
                .bwFont(.secondary)
                .foregroundStyle(.bwTextHeading)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) {
                    straight
                    Spacer(minLength: 0)
                    cancel(BWSecondaryButtonStyle(compact: true))
                }
                VStack(spacing: BWSpace.m) {
                    HStack(spacing: BWSpace.m) { straight }
                    cancel(BWSecondaryButtonStyle(fullWidth: true))
                }
            }
        }
    }

    @ViewBuilder
    private var straight: some View {
        if direction == .pull {
            HoldPullWays(session: session)
        }
    }

    private func cancel(_ style: BWSecondaryButtonStyle) -> some View {
        Button("Cancel") { session.cancelDirectionPick() }
            .buttonStyle(style)
    }
}
