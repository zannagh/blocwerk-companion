import SwiftUI

/// The cutting plan: each distinct piece once, with how many of it to cut.
struct PieceList: View {
    let pieces: [CutPiece]
    var bevelLabel = "bevel"
    /// The plan as a PDF to share; nil leaves the button out.
    var plan: CuttingPlanDocument?

    var body: some View {
        let groups = Self.groups(pieces)
        BWCard(title: "Cutting Plan (\(pieces.reduce(0) { $0 + $1.quantity }) pieces)") {
            if let plan {
                ShareLink(item: plan, preview: SharePreview(plan.title)) {
                    Label("Cutting plan PDF", systemImage: "arrow.down.doc")
                }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
            ForEach(groups.indices, id: \.self) { index in
                PieceCard(piece: groups[index].piece, count: groups[index].count, bevelLabel: bevelLabel)
            }
        }
    }

    /// Pieces with the same edges and bevels, in the order they first appear.
    static func groups(_ pieces: [CutPiece]) -> [(piece: CutPiece, count: Int)] {
        var order: [String] = []
        var found: [String: (piece: CutPiece, count: Int)] = [:]
        for piece in pieces {
            if let known = found[piece.key] {
                found[piece.key] = (known.piece, known.count + piece.quantity)
            } else {
                order.append(piece.key)
                found[piece.key] = (piece, piece.quantity)
            }
        }
        return order.compactMap { found[$0] }
    }
}
