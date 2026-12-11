import Foundation

/// The review as the screen shows it: the server's review with the answers given here laid over it until the server has
/// them, filtered to a panel and a group. Counts are worked out from what is shown, by the server's rule.
struct ReviewBoard: Equatable, Sendable {
    private(set) var review: UpdateReview
    /// Answers given here the server has not confirmed yet; nil means "taken back".
    private(set) var overlay: [String: ReviewAnswer?] = [:]
    var panel: UUID?
    var group: ReviewGroup?

    init(_ review: UpdateReview) {
        self.review = review
        group = Self.firstGroup(review.items)
    }

    /// Every item with the local answers on it.
    var items: [ReviewItem] {
        review.items.map { item in
            guard let local = overlay[item.key] else {
                return item
            }
            return item.answered(local ?? .undo)
        }
    }

    var counts: ReviewCounts {
        .of(items)
    }

    /// The items of the shown panel (all panels when nil).
    var onPanel: [ReviewItem] {
        items.filter { panel == nil || $0.panelId == panel }
    }

    /// The group chips for the shown panel, in the server's order, with their counts.
    var groups: [ReviewGroupCount] {
        ReviewCounts.of(onPanel).groups
    }

    /// The shown group's items.
    var inGroup: [ReviewItem] {
        onPanel.filter { $0.group == group }
    }

    /// The deck: the shown group's unanswered items, in the server's order.
    var queue: [ReviewItem] {
        inGroup.filter { !$0.isAnswered }
    }

    /// Items of a panel still to check, for its chip.
    func toCheck(on panelId: UUID) -> Int {
        items.count { $0.panelId == panelId && !$0.isAnswered }
    }

    func item(_ key: String) -> ReviewItem? {
        items.first { $0.key == key }
    }

    /// An answer given here: shown at once.
    mutating func record(_ key: String, _ answer: ReviewAnswer) {
        overlay[key] = .some(answer == .undo ? nil : answer)
    }

    /// The server's review is the truth again for `keys`, except those answered anew meanwhile (`keep`).
    mutating func settle(_ after: UpdateReview?, keys: [String], keep: (String) -> Bool) {
        if let after {
            review = after
        }
        for key in keys where !keep(key) {
            overlay.removeValue(forKey: key)
        }
        keepGroupShown()
    }

    /// A new read from the server, with no answer in flight.
    mutating func replace(_ after: UpdateReview) {
        review = after
        overlay.removeAll()
        keepGroupShown()
    }

    mutating func show(panel: UUID?) {
        self.panel = panel
        keepGroupShown()
    }

    /// A group with nothing left on the shown panel gives way to the first group that has items.
    private mutating func keepGroupShown() {
        if group == nil || !onPanel.contains(where: { $0.group == group }) {
            group = Self.firstGroup(onPanel)
        }
    }

    /// The first group with something to check, else the first group at all.
    private static func firstGroup(_ items: [ReviewItem]) -> ReviewGroup? {
        let groups = ReviewCounts.of(items).groups
        return (groups.first { $0.toCheck > 0 } ?? groups.first)?.group
    }
}
