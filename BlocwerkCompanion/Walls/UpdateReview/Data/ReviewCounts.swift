import Foundation

/// The counts of a review, by the server's one definition (`ReviewCounts.Of`): worked out here too, so the screen counts
/// answers given on it before the server has them.
struct ReviewCounts: Codable, Equatable, Sendable {
    /// Items that become look-over findings after Apply.
    var open: Int
    /// Unanswered items.
    var toCheck: Int
    var answered: Int
    var total: Int
    var groups: [ReviewGroupCount] = []

    static func of(_ items: [ReviewItem]) -> ReviewCounts {
        let groups = Dictionary(grouping: items, by: \.group)
            .sorted { $0.key.order < $1.key.order }
            .map { ReviewGroupCount(group: $0.key, counts: of(flat: $0.value)) }
        var counts = of(flat: items)
        counts.groups = groups
        return counts
    }

    private static func of(flat items: [ReviewItem]) -> ReviewCounts {
        ReviewCounts(
            open: items.count(where: \.isOpen),
            toCheck: items.count { !$0.isAnswered },
            answered: items.count(where: \.isAnswered),
            total: items.count)
    }
}
