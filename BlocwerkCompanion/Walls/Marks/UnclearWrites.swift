import Foundation

/// The words for writes the app cannot tell the owner of.
enum UnclearWrites {
    static let title = "Are these yours?"

    /// "3 changes on this iPhone were not sent: 2 logs, 1 comment (Dec 20 to Dec 22)."
    static func summary(_ items: [UnclearItem]) -> String {
        var counts: [(kind: MarkKindWords, count: Int)] = []
        for item in items {
            if let index = counts.firstIndex(where: { $0.kind == item.kind }) {
                counts[index].count += 1
            } else {
                counts.append((item.kind, 1))
            }
        }
        let kinds = counts.map { "\($0.count) \($0.count == 1 ? $0.kind.one : $0.kind.many)" }.joined(separator: ", ")
        let head = items.count == 1 ? "1 change on this iPhone was not sent" : "\(items.count) changes on this iPhone were not sent"
        return "\(head): \(kinds)\(days(items).map { " (\($0))" } ?? "")."
    }

    private static func days(_ items: [UnclearItem]) -> String? {
        let dates = items.compactMap(\.madeAt)
        guard let first = dates.min(), let last = dates.max() else {
            return nil
        }
        let from = ActivityFormat.formatted(first, "MMM d")
        let to = ActivityFormat.formatted(last, "MMM d")
        return from == to ? from : "\(from) to \(to)"
    }
}
