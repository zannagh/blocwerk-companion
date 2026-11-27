import SwiftUI

/// A soft coloured glow that goes away when the control is disabled.
struct BWGlow: ViewModifier {
    let color: Color

    @Environment(\.isEnabled) private var isEnabled

    func body(content: Content) -> some View {
        content
            .compositingGroup()
            .shadow(color: isEnabled ? color : .clear, radius: 6, y: 3)
    }
}
