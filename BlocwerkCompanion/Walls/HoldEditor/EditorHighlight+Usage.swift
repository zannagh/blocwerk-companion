import UIKit

/// "Usage": how many boulders use a hold, as a colour on the hold (the steps of `UsageStep`, the same on every wall).
extension EditorHighlight {
    /// Without `uses` the boulders are not known and the chips have no holds yet. A hold they say nothing about is in none.
    static func usage(_ holds: [EditedHold], uses: HoldUses?, isUnread: Bool = false) -> EditorHighlight {
        let counted = uses == nil ? [] : holds.compactMap { hold in hold.uses(in: uses).map { (id: hold.id, count: $0) } }
        let pending = isUnread ? "The boulders could not be read. Turn it off and on again." : "One moment"
        let steps = Dictionary(grouping: counted) { hold in UsageStep.of(hold.count).key }
        return EditorHighlight(
            key: .usage, name: "Usage", about: "How many boulders use each hold", nothing: "There is no hold on this photo",
            word: "in use", chips: UsageStep.all.map { chip($0, steps[$0.key] ?? []) },
            legend: "Boulders per hold, and the number of holds", pending: uses == nil ? pending : nil)
    }

    private static func chip(_ step: UsageStep, _ holds: [(id: UUID, count: Int)]) -> HighlightChip {
        let never = step.from == 0
        let lines = holds.map { ($0.id, HoldEditorText.uses($0.count)) }
        let numbers = never ? [] : holds.map { ($0.id, $0.count) }
        return HighlightChip(
            key: step.key, name: step.name, word: step.word, look: step.look, lines: Dictionary(lines) { first, _ in first },
            startsOff: never, numbers: Dictionary(numbers) { first, _ in first })
    }
}
