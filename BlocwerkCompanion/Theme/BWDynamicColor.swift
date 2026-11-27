import SwiftUI
import UIKit

/// A colour with a light and a dark value, each 0xRRGGBB with its own opacity.
struct BWDynamicColor: Sendable {
    let light: UInt32
    let dark: UInt32
    var lightOpacity: Double = 1
    var darkOpacity: Double = 1

    var uiColor: UIColor {
        UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? Self.make(dark, darkOpacity)
                : Self.make(light, lightOpacity)
        }
    }

    var color: Color {
        Color(uiColor: uiColor)
    }

    private static func make(_ hex: UInt32, _ opacity: Double) -> UIColor {
        UIColor(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: opacity)
    }
}
