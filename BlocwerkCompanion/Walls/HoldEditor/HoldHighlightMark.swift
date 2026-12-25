import CoreGraphics
import SwiftUI

/// A highlighted hold on the layer that is drawn: its look, its outline there and its number.
struct HoldHighlightMark {
    let look: HighlightLook
    let path: Path
    var number: Int?

    var box: CGRect {
        path.boundingRect
    }

    /// The shorter side of its box.
    var side: CGFloat {
        min(box.width, box.height)
    }

    /// Where its sign goes.
    var signBox: CGRect {
        Self.upperRight(of: box, size: HighlightLook.signSize)
    }

    /// A mark on the upper right of the outline in `box`. With a round hold the corner of its box is already beside it.
    static func upperRight(of box: CGRect, size: CGFloat) -> CGRect {
        CGRect(x: box.minX + box.width * 0.86 - size / 2, y: box.minY + box.height * 0.14 - size / 2, width: size, height: size)
    }
}
