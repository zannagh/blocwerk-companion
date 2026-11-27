import CoreText
import UIKit

/// Builds fonts from the variable font files by setting their axes.
enum BWFontFactory {
    private static let weightAxis = 0x7767_6874  // 'wght'
    private static let opticalSizeAxis = 0x6F70_737A  // 'opsz'
    private static let widthAxis = 0x7764_7468  // 'wdth'

    static func font(for style: BWTextStyle, traits: UITraitCollection? = nil) -> UIFont {
        var variation = [weightAxis: style.weight]
        if style.face == .bricolage {
            variation[opticalSizeAxis] = min(max(style.size, 12), 96)
            variation[widthAxis] = 100
        }
        var attributes: [UIFontDescriptor.AttributeName: Any] = [
            .family: style.face.family,
            UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): variation,
        ]
        if style.face == .manrope {
            // The same stylistic sets as the web app.
            attributes[.featureSettings] = ["ss01", "cv11"].map { tag in
                [
                    UIFontDescriptor.FeatureKey(rawValue: kCTFontOpenTypeFeatureTag as String): tag as Any,
                    UIFontDescriptor.FeatureKey(rawValue: kCTFontOpenTypeFeatureValue as String): 1,
                ]
            }
        }
        let base = UIFont(descriptor: UIFontDescriptor(fontAttributes: attributes), size: style.size)
        return UIFontMetrics(forTextStyle: style.relativeTo)
            .scaledFont(for: base, compatibleWith: traits)
    }
}
