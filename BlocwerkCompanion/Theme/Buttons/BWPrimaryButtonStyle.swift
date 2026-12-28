import SwiftUI

struct BWPrimaryButtonStyle: ButtonStyle {
    var compact = false
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: compact ? BWRadius.small : BWRadius.md)
        BWButtonChrome(compact: compact, fullWidth: fullWidth) {
            configuration.label
        }
        .foregroundStyle(.bwOnAccent)
        .background(configuration.isPressed ? Color.bwAccentFillPressed : .bwAccentFill, in: shape)
        .overlay {
            // The 1 pt highlight along the top edge.
            shape.strokeBorder(
                LinearGradient(
                    colors: [.white.opacity(0.18), .clear],
                    startPoint: .top, endPoint: .center))
        }
        .modifier(BWGlow(color: .bwAccentSoft))
        .modifier(BWButtonState(isPressed: configuration.isPressed))
    }
}

extension ButtonStyle where Self == BWPrimaryButtonStyle {
    static var bwPrimary: BWPrimaryButtonStyle { BWPrimaryButtonStyle() }
}
