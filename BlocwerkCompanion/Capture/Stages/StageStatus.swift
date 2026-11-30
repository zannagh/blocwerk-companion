import Foundation

/// Where the scan is: the stage, how far its goal is, and for the screen how much wall has been
/// found and whether it is still growing.
struct StageStatus: Equatable, Sendable {
    var stage = ScanStage.farPass
    /// The stage's goal, 0...1.
    var progress: Float = 0
    /// In the close strips: the straight set is done, now the set from the side.
    var stripsFromTheSide = false
    /// The closing pass ended where the scan started: all four stages are done.
    var isComplete = false
    /// Square metres of wall found so far.
    var mappedArea: Float = 0
    /// New wall surface arrived in the last moments.
    var isMapping = false
    /// When the stage (or the strips from the side) began because the last one stopped gaining,
    /// for the "next" hint; nil when its goal was met or it was skipped.
    var movedOnAt: TimeInterval?

    var instruction: String {
        isComplete ? "All four stages done: finish when you like." : stage.instruction(fromTheSide: stripsFromTheSide)
    }

    var canSkip: Bool {
        !isComplete
    }
}
