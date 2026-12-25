import CoreGraphics
import Foundation

/// What the last undo or redo did, as the editor says it over the photo and goes there.
struct HoldStepNotice: Equatable, Sendable {
    /// Counted up with every step, so that the same words come again as news.
    let id: Int
    let text: String
    /// The spot of the photo (0..1 per axis) the step was at.
    let spot: CGPoint?
    /// The model's counts of steps and picks as the step left them: with another edit or pick the words are old for good.
    let steps: Int
    let picks: Int
    /// Something else was done, or its time is over.
    var isOver = false
}
