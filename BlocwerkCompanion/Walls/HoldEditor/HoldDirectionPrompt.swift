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

    /// The four straight ways of a pull; VoiceOver's way to set one.
    @ViewBuilder
    private var straight: some View {
        if direction == .pull {
            way("arrow.down", "Pulled down, a jug", 0, 1)
            way("arrow.up", "Pulled up, an undercling", 0, -1)
            way("arrow.left", "Pulled to the left, a sidepull", -1, 0)
            way("arrow.right", "Pulled to the right, a sidepull", 1, 0)
        }
    }

    private func way(_ symbol: String, _ label: String, _ dx: Double, _ dy: Double) -> some View {
        Button { session.setPull(dx: dx, dy: dy) } label: {
            Image(systemName: symbol).frame(minWidth: 20, minHeight: 24)
        }
        .buttonStyle(BWSecondaryButtonStyle(compact: true))
        .accessibilityLabel(label)
    }

    private func cancel(_ style: BWSecondaryButtonStyle) -> some View {
        Button("Cancel") { session.cancelDirectionPick() }
            .buttonStyle(style)
    }
}
