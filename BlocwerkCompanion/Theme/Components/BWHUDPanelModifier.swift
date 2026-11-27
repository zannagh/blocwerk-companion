import SwiftUI

/// A nearly opaque surface for controls over the camera picture.
struct BWHUDPanelModifier: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.lg)
        content
            .foregroundStyle(.bwText)
            .background(Color.bwBgSurface.opacity(0.92), in: shape)
            .overlay { shape.strokeBorder(.bwBorder) }
            .bwShadow(.lg)
    }
}

extension View {
    func bwHUDPanel() -> some View {
        modifier(BWHUDPanelModifier())
    }
}
