import SwiftUI

/// The web revise's "Hold to see original": while the button is held, the picker shows the photo the boulder was set
/// on with its original holds; released, the picker is back for editing.
struct ReviseOriginalButton: View {
    @Binding var press: ReviseOriginalPress
    /// True only while a finger is on the button. SwiftUI puts it back to false when the gesture ends or is
    /// cancelled (a scroll taking over, an alert, the app leaving the foreground), which lowers the cover.
    @GestureState private var isPressed = false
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
                .gesture(
                    DragGesture(minimumDistance: 0).updating($isPressed) { _, state, _ in state = true })
                .onChange(of: isPressed) { _, now in press.pressChanged(now) }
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
