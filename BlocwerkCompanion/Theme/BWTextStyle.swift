import UIKit

/// One entry of the web app's type scale. Sizes are points at the default text size.
struct BWTextStyle: Sendable {
    let face: BWFontFace
    let size: CGFloat
    let weight: CGFloat
    /// Letter spacing in em.
    var tracking: CGFloat = 0
    var isUppercase = false
    /// Dynamic Type scales the style like this system style.
    var relativeTo = UIFont.TextStyle.body

    static let pageTitle = BWTextStyle(
        face: .bricolage, size: 25.6, weight: 700, tracking: -0.03, relativeTo: .title1)
    static let sectionTitle = BWTextStyle(
        face: .bricolage, size: 17.6, weight: 600, tracking: -0.02, relativeTo: .headline)
    static let brand = BWTextStyle(
        face: .bricolage, size: 17.6, weight: 700, tracking: -0.035, relativeTo: .headline)
    static let navTitle = BWTextStyle(
        face: .bricolage, size: 15.2, weight: 600, tracking: -0.02, relativeTo: .subheadline)
    static let itemName = BWTextStyle(
        face: .bricolage, size: 16.3, weight: 600, tracking: -0.015, relativeTo: .headline)
    static let stat = BWTextStyle(
        face: .bricolage, size: 28, weight: 600, tracking: -0.04, relativeTo: .title2)
    static let gradePill = BWTextStyle(
        face: .bricolage, size: 13.6, weight: 700, relativeTo: .subheadline)
    static let body = BWTextStyle(face: .manrope, size: 16, weight: 400, tracking: -0.005)
    static let secondary = BWTextStyle(
        face: .manrope, size: 14.4, weight: 400, relativeTo: .subheadline)
    static let small = BWTextStyle(face: .manrope, size: 13.6, weight: 400, relativeTo: .footnote)
    static let caption = BWTextStyle(
        face: .manrope, size: 12.5, weight: 400, tracking: 0.005, relativeTo: .caption1)
    static let overline = BWTextStyle(
        face: .manrope, size: 11.2, weight: 600, tracking: 0.08, isUppercase: true,
        relativeTo: .caption2)
    static let tabLabel = BWTextStyle(
        face: .manrope, size: 10.9, weight: 600, tracking: 0.02, relativeTo: .caption2)
    static let button = BWTextStyle(face: .manrope, size: 16, weight: 600, relativeTo: .headline)
    static let compactButton = BWTextStyle(
        face: .manrope, size: 14.4, weight: 600, relativeTo: .subheadline)
    static let chip = BWTextStyle(face: .manrope, size: 12.2, weight: 600, relativeTo: .caption1)
}
