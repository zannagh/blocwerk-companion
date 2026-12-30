import Foundation

/// What a boulder of a gym's section adds to its votes: the boulder's level and the levels its page offers.
struct GymVoteContext: Hashable, Sendable {
    var offered: [GradeLevel] = []
    var boulder: BoulderLevel?

    /// The gym says only "at least" the boulder's grade: that is no vote, and no level says more.
    var isOpenTop: Bool {
        boulder.map { $0.to == nil && !$0.exact } ?? false
    }
}
