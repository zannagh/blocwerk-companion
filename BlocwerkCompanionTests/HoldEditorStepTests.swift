import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The words of undo and redo, told from the panel before an edit and after it.
struct HoldEditorStepTests {
    private let ids = HoldBaseInstance.ids

    private func hold(_ index: Int, name: String? = nil, on base: Int? = nil) -> EditedHold {
        var hold = EditedHold(HoldBaseInstance.hold(ids[index], x: 0.2 * Double(index + 1), on: base.map { ids[$0] }))
        hold.name = name
        return hold
    }

    private func words(_ before: [EditedHold], _ after: [EditedHold], marked: ([UUID], [UUID]) = ([], [])) -> String {
        HoldEditorStep(
            before: HoldEditorSnapshot(holds: before, deleted: [], marked: marked.0),
            after: HoldEditorSnapshot(holds: after, deleted: [], marked: marked.1)).words
    }

    /// A hold, and the same one with something else.
    private func words(_ name: String?, _ edit: (inout EditedHold) -> Void) -> String {
        let before = hold(0, name: name)
        var after = before
        edit(&after)
        return words([before], [after])
    }

    @Test(arguments: [("Big jug", "Big jug"), (nil, "a hold")] as [(String?, String)])
    func addingRemovingAndMoving(_ name: String?, _ said: String) {
        #expect(words([], [hold(0, name: name)]) == "adding \(said)")
        #expect(words([hold(0, name: name)], []) == "removing \(said)")
        #expect(words(name) { $0.x += 0.1 } == "moving \(said)")
        #expect(words(name) { $0.y += 0.1 } == "moving \(said)")
    }

    @Test func aMovedPileIsCounted_AndARemovalUnderAnotherHoldIsTheRemoval() {
        let pile = [hold(0, name: "Big jug"), hold(1, on: 0), hold(2, on: 1)]
        let moved = pile.map { hold in
            var next = hold
            next.x += 0.1
            return next
        }
        #expect(words(pile, moved) == "moving 3 holds")
        // The lowest one is where the photo goes, wherever it stands in the list.
        let step = HoldEditorStep(
            before: HoldEditorSnapshot(holds: pile.reversed(), deleted: [], marked: []),
            after: HoldEditorSnapshot(holds: moved.reversed(), deleted: [], marked: []))
        #expect(step.placeBefore == CGPoint(x: pile[0].x, y: pile[0].y)
            && step.placeAfter == CGPoint(x: moved[0].x, y: moved[0].y))
        var freed = pile[1]
        freed.base = .wall
        #expect(words(pile, [freed, pile[2]]) == "removing Big jug")
    }

    @Test(arguments: [("Big jug", " of Big jug"), (nil, "")] as [(String?, String)])
    func aHoldsFields(_ name: String?, _ of: String) {
        #expect(words(name) { $0.color = "blue" } == "changing the colour\(of)")
        #expect(words(name) { $0.material = "Wood" } == "changing the material\(of)")
        #expect(words(name) { $0.category = "Foot" } == "changing the type\(of)")
        #expect(words(name) { $0.isOnKickboard = true } == "changing the kickboard\(of)")
        #expect(words(name) { $0.handType = "Jug" } == "changing the grip type\(of)")
        #expect(words(name) { $0.radius = 0.05 } == "changing the size\(of)")
        #expect(words(name) { $0.base = .on(ids[2]) } == "changing the base\(of)")
        #expect(words(name) { ($0.color, $0.material) = ("wood-medium", "Wood") } == "changing the material and colour\(of)")
        #expect(words(name) { ($0.color, $0.material, $0.radius) = ("blue", "PU", 0.05) } == "changing the details\(of)")
        #expect(words(name) { $0.outline = HoldShape(corners: []) } == "changing the outline\(of)")
        #expect(words(name) { $0.colorStillProposed = true } == "changing the suggested colour\(of)")
        #expect(words(name) { $0.needsReview = true } == "changing the details\(of)")
    }

    @Test func aRenameUsesTheNameBeforeIt() {
        #expect(words("Big jug") { $0.name = "Sloper" } == "changing the name of Big jug")
        #expect(words(nil) { $0.name = "Sloper" } == "changing the name")
    }

    @Test func marksAndTheRest() {
        let holds = [hold(0)]
        #expect(words(holds, holds, marked: ([], [ids[0]])) == "marking a hold as changed")
        #expect(words(holds, holds, marked: ([ids[0]], [])) == "taking back a mark")
        #expect(words(holds, holds) == "an edit")
    }
}
