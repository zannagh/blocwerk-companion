import Foundation

/// What a boulder of a gym's section adds to its votes: the boulder's level and the levels its page offers.
struct GymVoteContext: Hashable, Sendable {
    var offered: [GradeLevel] = []
    var boulder: BoulderLevel?

    /// The gym says only "at least" the boulder's grade: that is no vote, and no level says more.
    var isOpenTop: Bool {
        boulder.map { $0.to == nil && !$0.exact } ?? false
    }

    /// The votes know other levels than the page was read with: the gym switched or changed them meanwhile.
    func isStale(_ blocks: [GradeVoteBlock]) -> Bool {
        blocks.contains { block in
            guard let levels = block.levels else {
                return boulder != nil
            }
            return offered.isEmpty || levels.set?.id != boulder?.id
        }
    }
}
