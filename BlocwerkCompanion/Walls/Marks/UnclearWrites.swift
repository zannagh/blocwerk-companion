import Foundation

/// The words for writes made under an earlier sign-in.
enum UnclearWrites {
    static let title = "Logged before you signed in again"

    /// "3 changes on this iPhone were not sent: 2 logs, 1 comment (Dec 20 to Dec 22)."
    static func summary(_ marks: [QueuedMark]) -> String {
        var counts: [(kind: MarkKindWords, count: Int)] = []
        for mark in marks {
            let kind = MarkKindWords(mark.action)
            if let index = counts.firstIndex(where: { $0.kind == kind }) {
                counts[index].count += 1
            } else {
                counts.append((kind, 1))
            }
        }
        let kinds = counts.map { "\($0.count) \($0.count == 1 ? $0.kind.one : $0.kind.many)" }.joined(separator: ", ")
        let head = marks.count == 1 ? "1 change on this iPhone was not sent" : "\(marks.count) changes on this iPhone were not sent"
        return "\(head): \(kinds)\(days(marks).map { " (\($0))" } ?? "")."
    }

    private static func days(_ marks: [QueuedMark]) -> String? {
        guard let first = marks.map(\.createdAt).min(), let last = marks.map(\.createdAt).max() else {
            return nil
        }
        let from = ActivityFormat.formatted(first, "MMM d")
        let to = ActivityFormat.formatted(last, "MMM d")
        return from == to ? from : "\(from) to \(to)"
    }
}
