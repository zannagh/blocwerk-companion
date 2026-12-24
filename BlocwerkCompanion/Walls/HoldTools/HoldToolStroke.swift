import SwiftUI

/// One line a merge or split draws over the photo.
struct HoldToolStroke {
    let path: Path
    let color: Color
    let width: CGFloat
    var dash: [CGFloat] = []
}
