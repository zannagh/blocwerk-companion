import SwiftUI
import UIKit

struct BWFontModifier: ViewModifier {
    let style: BWTextStyle

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        let traits = UITraitCollection(
            preferredContentSizeCategory: UIContentSizeCategory(dynamicTypeSize))
        let font = BWFontFactory.font(for: style, traits: traits)
        content
            .font(Font(font))
            .tracking(style.tracking * font.pointSize)
            .textCase(style.isUppercase ? .uppercase : nil)
    }
}

extension View {
    func bwFont(_ style: BWTextStyle) -> some View {
        modifier(BWFontModifier(style: style))
    }
}
