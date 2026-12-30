import Foundation

/// A block's votes once more in the levels of a gym with its own grades; nil on a wall and while they are off.
struct GradeLevelVotes: Codable, Hashable, Sendable {
    /// The boulder's level.
    var set: GradeLevelName?
    /// Per level, easiest first, without the boulder's own.
    var votes: [GradeLevelVote] = []
    /// The reader's, where it was given as a level.
    var mine: GradeLevelName?
    var below: GradeLevelName?
    var above: GradeLevelName?
}
