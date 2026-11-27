import SwiftUI

/// The pressed nudge and the disabled look, applied to the whole button.
struct BWButtonState: ViewModifier {
    let isPressed: Bool

    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .grayscale(isEnabled ? 0 : 0.5)
            // Fade the button as one layer, not its fill and label separately.
            .compositingGroup()
            .opacity(isEnabled ? 1 : 0.45)
            .offset(y: isPressed ? 1 : 0)
    }
}
