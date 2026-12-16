import SwiftUI

/// The proposed wall seen from the front, to scale: the surfaces in the accent colour, unsure pieces grey (in the accent
/// once kept), and where the scan stops dashed.
struct ScanProposalOutline: View {
    let proposal: ScanModelProposal
    let kept: Set<String>

    private static let inset: CGFloat = 8

    var body: some View {
        Canvas { context, size in
            let place = Self.placement(points, in: size)
            for facet in proposal.facets {
                draw(facet, solid: true, in: &context, place)
            }
            for piece in proposal.unsure {
                draw(piece, solid: kept.contains(piece.id), in: &context, place)
            }
            for edge in proposal.edges where !edge.sure {
                guard let from = Self.point(edge.fromMm), let to = Self.point(edge.toMm) else {
                    continue
                }
                var line = Path()
                line.move(to: place(from))
                line.addLine(to: place(to))
                context.stroke(line, with: .color(.bwWarningText), style: StrokeStyle(lineWidth: 3, dash: [6, 4]))
            }
        }
        .aspectRatio(aspect, contentMode: .fit)
        .frame(maxWidth: .infinity, maxHeight: 280)
        .background(Color.bwBgSurfaceAlt, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    var points: [CGPoint] {
        (proposal.facets + proposal.unsure).flatMap { $0.frontMm.compactMap(Self.point) }
    }

    var aspect: CGFloat {
        let box = Self.box(points)
        guard box.height > 0 else {
            return 2
        }
        return min(max(box.width / box.height, 0.5), 3)
    }

    var accessibilityText: String {
        let stops = proposal.edges.filter { !$0.sure }.count
        let ends = stops == 0 ? "" : stops == 1 ? " The scan stops at one edge." : " The scan stops at \(stops) edges."
        return "Front view of the wall: " + proposal.facets.map(\.line).joined(separator: "; ") + "." + ends + unsureText
    }

    /// " Unsure pieces: Piece 1, 0.90 × 2.00 m, not kept; ..." (empty without any).
    private var unsureText: String {
        guard !proposal.unsure.isEmpty else {
            return ""
        }
        let pieces = proposal.unsure.enumerated().map { index, piece in
            let size = "\(ScanProposalFacet.metres(piece.widthMm)) × \(ScanProposalFacet.metres(piece.heightMm)) m"
            return "Piece \(index + 1), \(size), \(kept.contains(piece.id) ? "kept" : "not kept")"
        }
        return " Unsure pieces: " + pieces.joined(separator: "; ") + "."
    }

    private func draw(_ facet: ScanProposalFacet, solid: Bool, in context: inout GraphicsContext, _ place: (CGPoint) -> CGPoint) {
        let corners = facet.frontMm.compactMap(Self.point).map(place)
        guard corners.count > 2 else {
            return
        }
        let shape = Path { $0.addLines(corners); $0.closeSubpath() }
        let colour = solid ? Color.bwAccent : Color.bwTextSecondary
        context.fill(shape, with: .color(colour.opacity(0.18)))
        context.stroke(shape, with: .color(colour), lineWidth: 1.5)
    }

    static func point(_ pair: [Double]) -> CGPoint? {
        pair.count == 2 && pair.allSatisfy(\.isFinite) ? CGPoint(x: pair[0], y: pair[1]) : nil
    }

    static func box(_ points: [CGPoint]) -> CGRect {
        guard let first = points.first else {
            return .zero
        }
        return points.reduce(CGRect(origin: first, size: .zero)) { $0.union(CGRect(origin: $1, size: .zero)) }
    }

    /// From mm (z up) to the canvas (y down), one scale for both axes, centred.
    static func placement(_ points: [CGPoint], in size: CGSize) -> (CGPoint) -> CGPoint {
        let box = box(points)
        let room = CGSize(width: size.width - 2 * inset, height: size.height - 2 * inset)
        let scale = min(room.width / max(box.width, 1), room.height / max(box.height, 1))
        let dx = inset + (room.width - box.width * scale) / 2
        let dy = inset + (room.height - box.height * scale) / 2
        return { CGPoint(x: dx + ($0.x - box.minX) * scale, y: size.height - dy - ($0.y - box.minY) * scale) }
    }
}
