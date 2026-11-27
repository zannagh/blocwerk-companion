import SwiftUI

/// The Blocwerk logo on its navy tile, drawn by `scripts/make-icon.swift`.
struct BWBrandMark: View {
    var size: CGFloat = 96

    var body: some View {
        // The corner radius of an app icon.
        let shape = RoundedRectangle(cornerRadius: size * 0.225, style: .continuous)
        Image("BrandMark")
            .resizable()
            .frame(width: size, height: size)
            .clipShape(shape)
            .overlay { shape.strokeBorder(.bwBorder) }
            .bwShadow(.md)
            .accessibilityLabel("Blocwerk logo")
    }
}
