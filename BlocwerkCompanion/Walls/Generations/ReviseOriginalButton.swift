import SwiftUI

/// The web revise's "Hold to see original": while the button is held, the picker shows the photo the boulder was set
/// on with its original holds; released, the picker is back for editing.
struct ReviseOriginalButton: View {
    @Binding var press: ReviseOriginalPress
    /// Long enough to tell a press from a drag that scrolls the page.
    private static let holdTime: Duration = .milliseconds(150)
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Hold to see original")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .frame(maxWidth: .infinity)
                .padding(.vertical, BWSpace.l)
                .background(press.isShown ? Color.bwBgSurfaceAlt : .bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.small).strokeBorder(.bwBorder) }
                .contentShape(.rect)
                // `up` also comes when the touch is cancelled (an alert, the app leaving the foreground): the cover goes.
                .gesture(
                    PanelPressGesture(
                        holdTime: Self.holdTime, down: {}, moved: { _ in }, held: { press.pressChanged(true) },
                        up: { press.pressChanged(false) }))
                .accessibilityAddTraits(.isButton)
                .accessibilityValue(press.accessibilityValue)
                .accessibilityHint("Shows the boulder's original holds in place of the hold picker")
                .accessibilityAction { press.toggle() }
            Text("Press and hold to compare with the boulder's original holds. Release to keep editing.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        // Belt and braces beside the gesture's own reset: nothing stays covered after the page or the app went away.
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                press.reset()
            }
        }
        .onDisappear { press.reset() }
    }
}
