import Foundation

/// The review screen's own lines (the web's `UpdateReviewScreen` and `ReviewItemCard`).
extension ReviewCopy {
    /// "Used by A, B, C, D and 2 more".
    static func usedBy(_ boulders: [String]) -> String? {
        guard !boulders.isEmpty else {
            return nil
        }
        let more = boulders.count > 4 ? " and \(boulders.count - 4) more" : ""
        return "Used by \(boulders.prefix(4).joined(separator: ", "))\(more)"
    }

    /// Under the question: what happens when it is left alone, with the detector's confidence for a detection.
    static func detail(_ item: ReviewItem) -> String {
        let sure = item.stagedHoldId != nil ? item.confidence.map { " Confidence \(String(format: "%.2f", $0))." } ?? "" : ""
        return whenLeftAlone(item) + sure
    }

    /// The deck with nothing left in the shown group.
    static func empty(allAnswered: Bool) -> String {
        allAnswered ? "Everything is answered. Apply when you are ready." : "Nothing left to check here. Pick another group above."
    }

    /// The Undo note under the deck.
    static func lastAnswer(_ item: ReviewItem) -> String {
        let name = item.holdName.map { " (\($0))" } ?? ""
        return "Last answer, \(group(item.group).lowercased())\(name): \(answered(item))"
    }

    /// Answers that could not be sent.
    static func unsaved(_ count: Int) -> String {
        "\(plural(count, "answer")) not saved: the server could not be reached."
    }
}

extension ReviewCopy {
    /// How many items stay open for the look-over after Apply.
    static func openLine(_ open: Int) -> String {
        switch open {
        case 0: "Nothing stays open for the look-over."
        case 1: "1 item stays open for the look-over after Apply."
        default: "\(open) items stay open for the look-over after Apply."
        }
    }
}
