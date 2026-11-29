import Foundation

/// A volume's cutting plan and the angles to set the saw to, with the assembly for the preview.
struct VolumeResult: Equatable {
    var pieces: [CutPiece]
    var dihedralAngle: Double
    var baseBevelAngle: Double
    var miterAngle: Double
    var slantHeight: Double
    var apothem: Double
    var baseVertices: [CutPoint3]
    var apex: CutPoint3
    var bottomApex: CutPoint3?
    var ridgeVertices: [CutPoint3]?
}
