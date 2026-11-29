import Foundation

/// One piece to cut, laid flat: its outline, the length of each edge and the saw bevel on each edge.
struct CutPiece: Equatable {
    var name: String
    var quantity = 1
    var vertices: [CutPoint2]
    var bevels: [Double]
    var lengths: [Double]

    /// Pieces with the same edges and bevels are listed once, with a count.
    var key: String {
        let edges = lengths.map { ($0 * 10).rounded() / 10 }
        let angles = bevels.map { ($0 * 10).rounded() / 10 }
        return "\(edges)|\(angles)"
    }
}
