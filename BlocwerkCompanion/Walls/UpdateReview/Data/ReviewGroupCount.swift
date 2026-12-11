import Foundation

/// The counts of one group.
struct ReviewGroupCount: Codable, Equatable, Sendable {
    let group: ReviewGroup
    var open: Int
    var toCheck: Int
    var answered: Int
    var total: Int

    init(group: ReviewGroup, counts: ReviewCounts) {
        self.group = group
        open = counts.open
        toCheck = counts.toCheck
        answered = counts.answered
        total = counts.total
    }
}
