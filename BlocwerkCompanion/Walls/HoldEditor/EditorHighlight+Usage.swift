import UIKit

/// "Usage": how many boulders use a hold, as a colour on the hold that gets lighter with use, so it also reads without
/// colour vision. The steps are the same on every wall.
extension EditorHighlight {
    private static let usageSteps = [
        UsageStep(key: "u0", from: 0, name: "Never", word: "never used", color: rgb(0xFF, 0xFF, 0xFF)),
        UsageStep(key: "u1", from: 1, name: "1", word: "used by 1 boulder", color: rgb(0x8F, 0x7B, 0xEA)),
        UsageStep(key: "u2", from: 2, name: "2–3", word: "used by 2 or 3 boulders", color: rgb(0xD9, 0x5F, 0xB0)),
        UsageStep(key: "u4", from: 4, name: "4–5", word: "used by 4 or 5 boulders", color: rgb(0xFF, 0x8A, 0x5C)),
        UsageStep(key: "u6", from: 6, name: "6+", word: "used by 6 or more boulders", color: rgb(0xFF, 0xE6, 0x80)),
    ]

    /// Without `uses` the boulders are not known and the chips have no holds yet. A hold they say nothing about is in none.
    static func usage(_ holds: [EditedHold], uses: HoldUses?, isUnread: Bool = false) -> EditorHighlight {
        let counted = uses == nil ? [] : holds.compactMap { hold in hold.uses(in: uses).map { (id: hold.id, count: $0) } }
        let pending = isUnread ? "The boulders could not be read. Turn it off and on again." : "One moment"
        let steps = Dictionary(grouping: counted) { hold in usageSteps.last { $0.from <= hold.count }?.key }
        return EditorHighlight(
            key: .usage, name: "Usage", about: "How many boulders use each hold", nothing: "There is no hold on this photo",
            word: "in use", chips: usageSteps.map { chip($0, steps[$0.key] ?? []) },
            legend: "Boulders per hold, and the number of holds", pending: uses == nil ? pending : nil)
    }

    private static func chip(_ step: UsageStep, _ holds: [(id: UUID, count: Int)]) -> HighlightChip {
        let never = step.from == 0
        let look = HighlightLook(color: step.color, dash: never ? [2, 3] : [], sign: nil, painted: !never)
        let lines = holds.map { ($0.id, HoldEditorText.uses($0.count)) }
        let numbers = never ? [] : holds.map { ($0.id, $0.count) }
        return HighlightChip(
            key: step.key, name: step.name, word: step.word, look: look, lines: Dictionary(lines) { first, _ in first },
            startsOff: never, numbers: Dictionary(numbers) { first, _ in first })
    }
}
