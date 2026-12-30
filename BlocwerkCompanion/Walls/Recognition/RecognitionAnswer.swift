import CoreGraphics
import Foundation

/// How a running recognition answers (`…/recognition?attempt=&since=`, app API 1.19.0): counts, and the holds that
/// changed since `since`, each complete.
struct RecognitionAnswer: Decodable, Equatable, Sendable {
    let attempt: UUID
    let version: Int
    /// `Detecting`, `Outlining`, `Saving`, `Done` or `Failed`; any other word is still at work.
    let stage: String
    var holdCount = 0
    var volumeCount = 0
    var tracedCount = 0
    var holds: [Hold] = []

    struct Hold: Decodable, Equatable, Sendable {
        let id: Int
        /// The box, as shares of the photo.
        let x: Double
        let y: Double
        let width: Double
        let height: Double
        var volume = false
        var traced = false
        /// Offsets from the box's centre; nil for a hold that stays a circle.
        var shape: [DocumentPoint]?
        var color: String?
        var proposedPull: Pull?
    }

    /// The suggested pull direction; `certainty` runs from 0 to 20.
    struct Pull: Decodable, Equatable, Sendable {
        let dx: Double
        let dy: Double
        let certainty: Double

        var direction: RecognitionPullGuess.Direction {
            if certainty >= 6 {
                .sure(CGVector(dx: dx, dy: dy))
            } else if certainty >= 3 {
                .unsure(CGVector(dx: dx, dy: dy))
            } else {
                .unknown
            }
        }
    }
}
