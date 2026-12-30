import CoreGraphics
import Foundation

/// How a running recognition answers (`…/recognition?attempt=&since=`, from app API 1.19.0): counts, and the holds that
/// changed since `since`, each complete.
struct RecognitionAnswer: Decodable, Equatable, Sendable {
    let attempt: UUID
    let version: Int
    /// `Detecting`, `Outlining`, `Saving`, `Directing` (from 1.20.0), `Done` or `Failed`; any other word is still at work.
    let stage: String
    /// Without the volumes.
    var holdCount = 0
    /// For how many holds a pull direction is looked for; nil before 1.20.0.
    var directionCount: Int?
    /// At the end with some missing: whether the instance still works on them; nil before 1.21.0.
    var directionsPending: Bool?
    var holds: [Hold] = []

    /// More may come: also after the holds are stored, while pull directions are suggested for them.
    var isRunning: Bool {
        stage != "Done" && stage != "Failed"
    }

    struct Hold: Decodable, Equatable, Sendable {
        let id: Int
        /// The box's centre and size, as shares of the photo.
        let x: Double
        let y: Double
        let width: Double
        let height: Double
        var volume = false
        var traced = false
        /// Offsets from the box's centre; nil for a hold that stays a circle.
        var shape: [DocumentPoint]?
        var shapeHoles: [[DocumentPoint]]?
        var color: String?
        var proposedPull: ProposedPull?

        var hold: RecognitionHold {
            let ring = { (points: [DocumentPoint]) in points.map { CGPoint(x: x + $0.dx, y: y + $0.dy) } }
            return RecognitionHold(
                id: id, box: CGRect(x: x - width / 2, y: y - height / 2, width: width, height: height), isVolume: volume,
                isTraced: traced, outline: shape.map(ring), holes: (shapeHoles ?? []).map(ring), color: color,
                pull: proposedPull?.direction)
        }
    }
}
