import Foundation

/// One piece of what a running recognition has found. The pieces say nothing about how they travel: whoever reads them
/// from an instance turns its answers into these.
enum RecognitionPiece: Equatable, Sendable {
    /// The search began.
    case searching
    /// The search is over: this many holds there are, volumes not counted.
    case found(Int)
    /// Holds as far as they are known, each complete: one that came before is replaced.
    case holds([RecognitionHold])
    /// Everything is recognised and being stored.
    case saving
    /// The holds are stored, and for this many of them pull directions are being suggested.
    case directing(Int)
    /// Whether the instance still works on the directions that are missing at the end.
    case goesOn(Bool)
    /// The line to the instance broke, or is back.
    case connection(isLost: Bool)
    /// Nothing more comes.
    case finished
    /// The instance started over: every hold is forgotten.
    case restart
    case failed
    /// Nothing to watch: an older instance, or none running. The place says what it said before there was this.
    case unavailable

    var isDirecting: Bool {
        if case .directing = self { true } else { false }
    }
}
