import CoreGraphics
import Foundation

struct RecognitionOutline: Equatable, Sendable {
    let id: UUID
    /// At least three points, as shares of the photo.
    let points: [CGPoint]
    /// The hold's colour key, when it was told.
    let color: String?
}

/// The direction a climber would pull on a hold, as an offset in shares of the photo.
struct RecognitionPullGuess: Equatable, Sendable {
    enum Direction: Equatable, Sendable {
        case sure(CGVector)
        /// A guess: drawn dashed.
        case unsure(CGVector)
        /// Nobody can tell: drawn as a question mark.
        case unknown
    }

    let id: UUID
    let direction: Direction
}

/// A found hold as far as it is known.
struct RecognitionHold: Equatable, Identifiable, Sendable {
    let id: UUID
    var box: CGRect
    var outline: [CGPoint]?
    var color: String?
    var pull: RecognitionPullGuess.Direction?

    /// The outline, else the oval in the box.
    var shape: [CGPoint] {
        if let outline, outline.count >= 3 {
            return outline
        }
        return (0..<24).map { step in
            let angle = Double(step) / 24 * 2 * .pi
            return CGPoint(x: box.midX + box.width / 2 * cos(angle), y: box.midY + box.height / 2 * sin(angle))
        }
    }
}
