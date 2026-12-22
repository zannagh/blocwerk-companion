import SwiftUI

/// A bare glyph with a 40 by 44 touch target.
struct BWIconButtonStyle: ButtonStyle {
    var color = Color.bwTextSecondary

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.iconOnly)
            .font(.system(size: 20))
            .foregroundStyle(color)
            .frame(minWidth: 40, minHeight: 44)
            .contentShape(.rect)
            .opacity(isEnabled ? (configuration.isPressed ? 0.6 : 1) : 0.35)
    }
}

extension ButtonStyle where Self == BWIconButtonStyle {
    static var bwIcon: BWIconButtonStyle { BWIconButtonStyle() }
}
