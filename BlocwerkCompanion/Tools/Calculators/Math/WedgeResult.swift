import Foundation

/// An angle change wedge: its pieces, the side view and the numbers to set up the saw.
struct WedgeResult: Equatable {
    var pieces: [CutPiece]
    var crossSection: [CutPoint2]
    var crossSectionLabels: [String]
    var crossSectionEdgeLengths: [Double]
    var crossSectionEdgeAngles: [Double]
    var angleChange: Double
    var lowerPortionAngle: Double?
    var lowerPortionLength: Double
    var faceToLowerFold: Double?
    var lowerToWallFold: Double?
    var depth: Double
    var wallFootprint: Double
    var overallWidth: Double
}
