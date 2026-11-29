import SwiftUI

/// One piece laid flat, with each edge's length and bevel written beside it.
struct PieceDiagram: View {
    let piece: CutPiece
    var maxSide: CGFloat = 300

    var body: some View {
        Canvas { context, size in
            guard piece.vertices.count >= 3 else {
                return
            }
            // The web draws with y pointing down, so the piece's y is flipped.
            let flat = piece.vertices.map { CutPoint2(x: $0.x, y: -$0.y) }
            let transform = DiagramTransform(points: flat, margin: 0.18, size: size)
            context.fill(transform.path(flat), with: .color(.bwBgSurfaceAlt))
            context.stroke(transform.path(flat), with: .color(.bwTextHeading), lineWidth: 1.5)
            for index in flat.indices {
                label(index, flat: flat, in: &context, transform: transform)
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: maxSide)
        .accessibilityHidden(true)
    }

    /// The length on the outside of an edge and the bevel on the inside.
    private func label(_ index: Int, flat: [CutPoint2], in context: inout GraphicsContext, transform: DiagramTransform) {
        let a = flat[index]
        let b = flat[(index + 1) % flat.count]
        let dx = b.x - a.x
        let dy = b.y - a.y
        let size = (dx * dx + dy * dy).squareRoot()
        guard size > 0 else {
            return
        }
        let extent = flat.map(\.x).max()! - flat.map(\.x).min()!
        let pad = max(extent, flat.map(\.y).max()! - flat.map(\.y).min()!) * 0.18 * 0.4 * 2
        let mid = CutPoint2(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
        let out = CutPoint2(x: mid.x + (-dy / size) * pad, y: mid.y + (dx / size) * pad)
        let inside = CutPoint2(x: mid.x - (-dy / size) * pad, y: mid.y - (dx / size) * pad)
        context.draw(
            Text("\(GeometryMath.one(piece.lengths[index])) mm").font(.system(size: 11, weight: .semibold)).foregroundColor(.bwAccent),
            at: transform.map(out))
        context.draw(
            Text("\(GeometryMath.one(piece.bevels[index]))°").font(.system(size: 10)).foregroundColor(.bwTextSecondary),
            at: transform.map(inside))
    }
}
