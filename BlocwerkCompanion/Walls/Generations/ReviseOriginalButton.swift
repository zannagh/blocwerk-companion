import SwiftUI

/// The web revise's "Hold to see original": while the button is held, the picker shows the photo the boulder was set
/// on with its original holds; released, the picker is back for editing.
struct ReviseOriginalButton: View {
    @Binding var isShown: Bool
    @GestureState private var isPressed = false

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Hold to see original")
                .bwFont(.button)
                .foregroundStyle(.bwTextHeading)
                .frame(maxWidth: .infinity)
                .padding(.vertical, BWSpace.l)
                .background(isShown ? Color.bwBgSurfaceAlt : .bwBgSurface, in: .rect(cornerRadius: BWRadius.small))
                .overlay { RoundedRectangle(cornerRadius: BWRadius.small).strokeBorder(.bwBorder) }
                .contentShape(.rect)
                .gesture(
                    DragGesture(minimumDistance: 0).updating($isPressed) { _, state, _ in state = true })
                .onChange(of: isPressed) { _, now in isShown = now }
                .accessibilityAddTraits(.isButton)
                .accessibilityHint("Shows the boulder's original holds")
                .accessibilityAction { isShown.toggle() }
            Text("Press and hold to compare with the boulder's original holds. Release to keep editing.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
        }
        .onDisappear { isShown = false }
    }
}
