import CoreGraphics
import Foundation

/// One piece of what a running recognition has found. All places are shares of the photo, 0 to 1 across and down.
/// The pieces say nothing about how they travel: whoever reads them from an instance turns its answers into these.
enum RecognitionPiece: Equatable, Sendable {
    /// The part of the photo that is being searched now.
    case searching(CGRect)
    /// Holds found, as rough boxes.
    case boxes([RecognitionBox])
    /// The search is over: this many holds there are.
    case found(Int)
    case outlines([RecognitionOutline])
    case pulls([RecognitionPullGuess])
    /// The line to the instance broke, or is back.
    case connection(isLost: Bool)
    /// Nothing more comes. `hasPulls` is false where no pull directions were asked for or made.
    case finished(hasPulls: Bool)
    /// The instance started over: every hold is forgotten.
    case restart
    case failed
    /// Nothing to watch: an older instance, or none running any more. The place says what it said before there was this.
    case unavailable
}

struct RecognitionBox: Equatable, Sendable {
    let id: Int
    let box: CGRect
}
