import SwiftUI

/// Everything seen so far, flattened onto the wall's direction, so missed corners show without
/// walking back.
struct CoverageStrip: View {
    let cells: [StripCell]

    var body: some View {
        Canvas { context, size in
            guard let bounds = StripBounds(cells) else {
                return
            }
            let scale = min(size.width / CGFloat(bounds.width), size.height / CGFloat(bounds.height))
            let left = (size.width - CGFloat(bounds.width) * scale) / 2
            let bottom = (size.height + CGFloat(bounds.height) * scale) / 2
            let side = max(CGFloat(CoverageRules.surfelSize) * scale, 1)
            for cell in cells.sorted(by: { $0.status < $1.status }) {
                let rect = CGRect(
                    x: left + CGFloat(cell.position.x - bounds.minimum.x) * scale - side / 2,
                    y: bottom - CGFloat(cell.position.y - bounds.minimum.y) * scale - side / 2,
                    width: side, height: side)
                context.fill(Path(rect), with: .color(cell.status.color))
            }
        }
        .accessibilityLabel("Coverage of everything seen so far")
    }
}
