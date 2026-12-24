import CoreGraphics
import SwiftUI

/// A bright hold on the layer that is drawn: its kind and its outline there.
struct HoldChangeMark {
    let kind: PanelHoldChange.Kind
    let path: Path

    var box: CGRect {
        path.boundingRect
    }

    /// The shorter side of its box.
    var side: CGFloat {
        min(box.width, box.height)
    }

    /// Where its sign goes: on the upper right of the outline. With a round hold the corner of its box is already beside it.
    var signBox: CGRect {
        let size = HoldChangeLook.signSize
        return CGRect(
            x: box.minX + box.width * 0.86 - size / 2, y: box.minY + box.height * 0.14 - size / 2, width: size, height: size)
    }
}
