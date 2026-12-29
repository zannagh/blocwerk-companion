import SwiftUI

/// The four straight ways of a pull; VoiceOver's way to set one.
struct HoldPullWays: View {
    let session: HoldEditorSession

    var body: some View {
        way("arrow.down", "Pulled down, a jug", 0, 1)
        way("arrow.up", "Pulled up, an undercling", 0, -1)
        way("arrow.left", "Pulled to the left, a sidepull", -1, 0)
        way("arrow.right", "Pulled to the right, a sidepull", 1, 0)
    }

    private func way(_ symbol: String, _ label: String, _ dx: Double, _ dy: Double) -> some View {
        Button { session.setPull(dx: dx, dy: dy) } label: {
            Image(systemName: symbol).frame(minWidth: 20, minHeight: 24)
        }
        .buttonStyle(BWSecondaryButtonStyle(compact: true))
        .accessibilityLabel(label)
    }
}
