import UIKit

/// How a highlighted hold looks on the photo and on its chip: a colour, a kind of line and a sign or a number, so colour is
/// never alone. The same as in the web's editor. The photo is dark in both themes, so the colours do not change with them.
struct HighlightLook: Equatable, Sendable {
    static let signSize: CGFloat = 17
    /// The thin edge around lines and signs, so they are seen on any photo.
    static let edge = UIColor(red: 10 / 255, green: 10 / 255, blue: 20 / 255, alpha: 0.85)
    /// What lies over the photo beside the bright holds.
    static let dark = UIColor(white: 0, alpha: 0.62)

    let color: UIColor
    let dash: [CGFloat]
    /// Nil for a chip with a patch of its colour instead.
    let sign: HighlightSign?
    /// The hold itself has the colour, not only its outline.
    var painted = false
    /// Its chip is off: the hold stays dark, with one thin line.
    var isFaint = false
}
