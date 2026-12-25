import Foundation

/// Which answers are final here, said before they are given, and the words of "use the new hold" asked per boulder.
extension LookOverCardCopy {
    static let perBoulderQuestion = "Should this boulder use the new hold in that place?"

    /// The line under the answers: the server takes back only "it is fine" (of a discarded detection always, of the
    /// others while the look-over waits, and never once the hold is gone) and "add as a hold". Nil when every shown answer
    /// can be undone.
    static func finalNote(_ f: LookOverFinding, isPending: Bool) -> String? {
        let shown = LookOverDeck.buttons(f)
        let final = shown.filter { answer in
            switch answer {
            case .addHold, .useNewHold: false
            case .settle: f.kind != .discardedDetection && (!isPending || (f.isOpen && f.details.holdId == nil))
            default: true
            }
        }
        var lines: [String] = []
        if !final.isEmpty {
            lines.append("\(listed(final.map { "“\(button(f, $0))”" })) cannot be undone here.")
        }
        if shown.contains(.useNewHold) {
            lines.append("A wall admin can undo “\(button(f, .useNewHold))” under Wall settings, Possible duplicate holds.")
        }
        return lines.isEmpty ? nil : lines.joined(separator: " ")
    }

    /// What the merge does with a yes or no per boulder. With every boulder a no it is a removal, which is final.
    static func newHoldQuestion(_ f: LookOverFinding, declined: Int) -> String {
        let count = f.boulders.count
        let what = "\(ReviewCopy.plural(count, "boulder")) (\(names(f))) use\(count == 1 ? "s" : "") the old hold. A boulder you say yes "
            + "for uses the new hold from now on, with the same mark; one you say no for becomes historic with the old hold. "
            + "The old hold is removed."
        return declined < count
            ? "\(what) A wall admin can undo this under Wall settings, Possible duplicate holds."
            : "\(what) This cannot be undone here."
    }

    static func newHoldConfirm(boulders: Int, declined: Int) -> String {
        if declined == 0 {
            return "Merge into the new hold"
        }
        return declined >= boulders ? "Remove the old hold" : "Move \(boulders - declined), retire \(declined)"
    }

    /// Nil when every boulder moves.
    static func retiredLine(_ names: [String]) -> String? {
        guard !names.isEmpty else {
            return nil
        }
        let (become, their) = names.count == 1 ? ("becomes", "its hold") : ("become", "their hold")
        return "\(listed(names)) \(become) historic, because \(their) is gone."
    }

    private static func listed(_ words: [String]) -> String {
        words.count < 2 ? words.joined() : "\(words.dropLast().joined(separator: ", ")) and \(words[words.count - 1])"
    }
}
