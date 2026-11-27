import SwiftUI

/// A surface panel: 1 pt light border, large radius, small shadow.
struct BWCardModifier: ViewModifier {
    var padding: CGFloat

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: BWRadius.lg)
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.bwBgSurface, in: shape)
            .overlay { shape.strokeBorder(.bwBorderLight) }
            .bwShadow(.sm)
    }
}

extension View {
    func bwCard(padding: CGFloat = BWSpace.xxxl) -> some View {
        modifier(BWCardModifier(padding: padding))
    }
}
