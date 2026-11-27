import SwiftUI

struct BWSecondaryButtonStyle: ButtonStyle {
    var compact = false
    var fullWidth = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.md)
        BWButtonChrome(compact: compact, fullWidth: fullWidth) {
            configuration.label
        }
        .foregroundStyle(.bwTextHeading)
        .background(configuration.isPressed ? Color.bwBgSurfaceAlt : .bwBgSurface, in: shape)
        .overlay { shape.strokeBorder(.bwBorder) }
        .modifier(BWGlow(color: BWShadow.sm.color))
        .modifier(BWButtonState(isPressed: configuration.isPressed))
    }
}

extension ButtonStyle where Self == BWSecondaryButtonStyle {
    static var bwSecondary: BWSecondaryButtonStyle { BWSecondaryButtonStyle() }
}
