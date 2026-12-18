import Foundation

/// What a read of a boulder's older state came to.
enum BoulderOriginalAnswer: Equatable, Sendable {
    /// The older state, ready to draw.
    case original(BoulderOriginal)
    /// The instance says the boulder has no older state.
    case nothingOlder
    /// It has one, but none of its holds lands on a photo of that generation.
    case unshowable
    /// The read was cancelled: it is no answer, and whatever replaced it decides.
    case cancelled
    /// No answer: offline, or an instance without the routes.
    case failed
}
