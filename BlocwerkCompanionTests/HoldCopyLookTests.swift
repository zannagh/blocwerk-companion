import Foundation
import Testing
@testable import Blocwerk

/// "Copy look" copies what is ticked, by the web's rules.
@MainActor
struct HoldCopyLookTests {
    private let ids = HoldBaseInstance.ids

    /// A wooden foot hold on the kickboard with a size and a grip type of its own.
    private var source: EditedHold {
        var hold = EditedHold(x: 0.2, y: 0.5, radius: 0.05, category: "Hand")
        hold.paint("wood-dark")
        (hold.handType, hold.isOnKickboard) = ("Sloper", true)
        return hold
    }

    /// One hold, not a new one at each read.
    private let target: EditedHold = {
        var hold = EditedHold(x: 0.6, y: 0.5)
        (hold.color, hold.material, hold.handType) = ("red", "PU", "Jug")
        return hold
    }()

    private func copied(_ parts: Set<LookPart>, of source: EditedHold, onto target: EditedHold) -> EditedHold {
        var hold = target
        hold.take(parts, of: source)
        return hold
    }

    @Test func eachTickAloneWritesOnlyItsOwn() {
        var expected = target
        expected.radius = 0.05
        #expect(copied([.size], of: source, onto: target) == expected)
        expected = target
        expected.handType = "Sloper"
        #expect(copied([.gripType], of: source, onto: target) == expected)
        expected = target
        expected.isOnKickboard = true
        #expect(copied([.kickboard], of: source, onto: target) == expected)
        var foot = source
        foot.category = "Foot"
        expected = target
        expected.category = "Foot"
        #expect(copied([.kind], of: foot, onto: target) == expected)
    }

    /// The colour takes the material along only when the target's cannot wear it, and the material its colour likewise.
    @Test func colourAndMaterialStayInStep() {
        let colour = copied([.colour], of: source, onto: target)
        #expect(colour.color == "wood-dark" && colour.material == "Wood")
        var plastic = source
        (plastic.color, plastic.material) = ("blue", "PE")
        let kept = copied([.colour], of: plastic, onto: target)
        #expect(kept.color == "blue" && kept.material == "PU")
        let material = copied([.material], of: source, onto: target)
        #expect(material.color == "wood-medium" && material.material == "Wood")
        let both = copied([.material, .colour], of: plastic, onto: target)
        #expect(both.color == "blue" && both.material == "PE")
    }

    @Test func aFootholdGetsNoGripType() {
        var foot = source
        (foot.category, foot.handType) = ("Foot", nil)
        let made = copied([.kind, .gripType], of: foot, onto: target)
        // As the Hand/Foot picker: what it had is only not shown.
        #expect(made.category == "Foot" && made.handType == "Jug")
        var wasFoot = target
        (wasFoot.category, wasFoot.handType) = ("Foot", nil)
        #expect(copied([.gripType], of: source, onto: wasFoot).handType == nil)
        #expect(copied([.kind, .gripType], of: source, onto: wasFoot).handType == "Sloper")
    }

    @Test func anOutlinedHoldKeepsItsSize() {
        var outlined = target
        outlined.outline = HoldShape(corners: [(-0.02, -0.02), (0.02, -0.02), (0, 0.02)].map { DocumentPoint(dx: $0.0, dy: $0.1) })
        #expect(copied([.size], of: source, onto: outlined) == outlined)
    }

    @Test func oneTapIsOneStepAndNothingTickedChangesNothing() async {
        let model = await HoldBaseInstance().model()
        model.change(ids[0]) { $0.handType = "Crimp" }
        let session = HoldEditorSession(model: model, tools: nil)
        #expect(session.copiedParts == [.colour, .gripType])
        session.choose(.copy)
        session.copiedParts = []
        session.tap(ids[0], at: .zero)
        #expect(session.lookSource == nil)
        session.copiedParts = Set(LookPart.allCases)
        session.tap(ids[0], at: .zero)
        let before = model.holds
        session.tap(ids[1], at: .zero)
        #expect(model.holds[1].handType == "Crimp")
        session.undo()
        #expect(model.holds == before)
        session.copiedParts = []
        session.tap(ids[1], at: .zero)
        #expect(model.holds == before && model.history.canRedo)
        // A copy that changes nothing makes no step.
        session.copiedParts = [.colour]
        session.tap(ids[2], at: .zero)
        #expect(model.history.canRedo)
    }

    @Test func theHintNamesWhatIsCopiedWhenItIsShort() {
        var hold = source
        hold.name = "Big jug"
        #expect(HoldEditorText.copyHint([], source: hold) == "Choose what to copy.")
        #expect(HoldEditorText.copyHint([.colour], source: nil) == "Tap the hold to copy from.")
        #expect(HoldEditorText.copyHint([.gripType, .colour], source: hold) == "Copying colour and grip type of Big jug. Tap holds.")
        #expect(HoldEditorText.copyHint([.size, .kind, .colour], source: hold) == "Copying Big jug. Tap holds.")
        #expect(HoldEditorText.ticked([.kickboard, .kind]) == "kind, kickboard")
        #expect(HoldEditorText.ticked([]) == "Nothing")
    }
}
