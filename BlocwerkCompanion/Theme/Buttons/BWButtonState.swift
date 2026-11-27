import SwiftUI

/// The pressed nudge and the disabled look, applied to the whole button.
struct BWButtonState: ViewModifier {
    let isPressed: Bool

    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .offset(y: isPressed ? 1 : 0)
            .saturation(isEnabled ? 1 : 0.5)
            .opacity(isEnabled ? 1 : 0.45)
    }
}
