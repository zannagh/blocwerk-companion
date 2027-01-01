import simd

/// Frees one hold from the wall and its neighbours. Works in the hold's own axes (see `HoldBox.frame`): the wall is
/// z = 0 and the hold is at the origin.
enum HoldCutter {
    /// How far above the wall the cut may be. The lowest that frees the hold is taken.
    static let heights: [Float] = [0.003, 0.005, 0.008, 0.012]
    /// A cut up to here that frees the hold is taken as it is. Only where none does are the parts that run out of the
    /// box cut off along a crease (`HoldSplitter`), before the cut goes higher or the hold counts as not free.
    static let highestBeforeSplitting: Float = 0.008
    /// This near to the side of the box a shape reaches it.
    private static let sideMargin: Float = 0.002

    static func cut(
        _ mesh: HoldMesh, width: Float, heights: [Float] = heights, mostSplit: Int = HoldSplitter.mostTriangles
    ) -> HoldCut? {
        let mesh = mesh.withoutBrokenTriangles()
        var last: HoldCut?
        var low: [HoldCut] = []
        var wasAsked = false
        for height in heights {
            if height > highestBeforeSplitting, !wasAsked {
                wasAsked = true
                if let split = split(low, width: width, mostTriangles: mostSplit) {
                    return split
                }
            }
            let above = PlaneCutter.cut(mesh) { $0.z - height }
            guard let piece = middlePiece(of: above, width: width) else {
                continue
            }
            let cut = HoldCut(mesh: piece, height: height, isFree: !reachesSide(piece, width: width))
            if cut.isFree {
                return cut
            }
            last = cut
            if height <= highestBeforeSplitting {
                low.append(cut)
            }
        }
        return (wasAsked ? nil : split(low, width: width, mostTriangles: mostSplit)) ?? last
    }

    static func reachesSide(_ mesh: HoldMesh, width: Float) -> Bool {
        let edge = width / 2 - sideMargin
        return mesh.positions.contains { max(abs($0.x), abs($0.y)) > edge }
    }

    /// The lowest of these cuts that can be parted from what runs out of the box.
    private static func split(_ cuts: [HoldCut], width: Float, mostTriangles: Int) -> HoldCut? {
        for cut in cuts {
            if let hold = HoldSplitter.split(cut.mesh, width: width, mostTriangles: mostTriangles) {
                return HoldCut(mesh: hold, height: cut.height, isFree: true, isSplit: true, withNeighbour: cut.mesh)
            }
        }
        return nil
    }

    /// The piece with the most surface near the middle of the box.
    static func middlePiece(of mesh: HoldMesh, width: Float) -> HoldMesh? {
        let radius = width / 4
        var best: [Int] = []
        var bestArea: Float = 0
        for piece in MeshPieces.of(mesh) {
            let near = piece.filter { triangle in
                let corner = mesh.positions[Int(mesh.indices[triangle * 3])]
                return simd_length(SIMD2(corner.x, corner.y)) < radius
            }
            let area = near.reduce(Float(0)) { $0 + mesh.area(ofTriangle: $1) }
            if area > bestArea {
                (best, bestArea) = (piece, area)
            }
        }
        return best.isEmpty ? nil : mesh.keeping(triangles: best)
    }
}
