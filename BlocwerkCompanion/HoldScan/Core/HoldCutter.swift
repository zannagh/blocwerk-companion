import simd

/// Frees one hold from the wall and its neighbours. Works in the hold's own axes (see `HoldBox.frame`): the wall is
/// z = 0 and the hold is at the origin.
enum HoldCutter {
    /// How far above the wall the cut may be. The lowest that frees the hold is taken; before one that would take a
    /// part of the hold with it (`HoldCutText.usualHeight`), touching neighbours are cut off instead, where that is clear
    /// (`HoldSplitter`).
    static let heights: [Float] = [0.003, 0.005, 0.008, 0.012]

    static func cut(_ mesh: HoldMesh, width: Float, heights: [Float] = heights) -> HoldCut? {
        var last: HoldCut?
        var low: [HoldCut] = []
        for height in heights {
            if height > HoldCutText.usualHeight, let split = split(low, width: width) {
                return split
            }
            let above = PlaneCutter.cut(mesh) { $0.z - height }
            guard let piece = middlePiece(of: above, width: width) else {
                continue
            }
            let edge = width / 2 - 0.002
            let reachesSide = piece.positions.contains { max(abs($0.x), abs($0.y)) > edge }
            let cut = HoldCut(mesh: piece, height: height, isFree: !reachesSide)
            if !reachesSide {
                return cut
            }
            last = cut
            if height <= HoldCutText.usualHeight {
                low.append(cut)
            }
        }
        return last
    }

    /// The lowest of these cuts that can be parted from its neighbours.
    private static func split(_ cuts: [HoldCut], width: Float) -> HoldCut? {
        for cut in cuts {
            if let hold = HoldSplitter.split(cut.mesh, width: width) {
                return HoldCut(mesh: hold, height: cut.height, isFree: true, isSplit: true)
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
