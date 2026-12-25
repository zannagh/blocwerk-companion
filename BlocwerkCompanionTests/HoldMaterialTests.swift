import Foundation
import Testing
@testable import Blocwerk

/// A hold's colour and material stay in step.
@MainActor
struct HoldMaterialTests {
    private func hold(_ color: String?, _ material: String?) -> EditedHold {
        var hold = EditedHold(clientId: HoldBaseInstance.ids[0], x: 0.5, y: 0.5)
        (hold.color, hold.material, hold.colorStillProposed) = (color, material, true)
        return hold
    }

    @Test(arguments: [
        ("wood-dark", "PU", "Wood"), ("Wood-Light", nil, "Wood"), ("blue", "Wood", nil), ("teal", "Wood", nil),
        ("blue", "PE", "PE"), (nil, "Wood", "Wood"),
    ] as [(String?, String?, String?)])
    func paintingSetsTheMaterial(color: String?, before: String?, after: String?) {
        var hold = hold("red", before)
        hold.paint(color)
        #expect(hold.color == color && hold.material == after && !hold.colorStillProposed)
    }

    /// Colour and material before, the material chosen, and the colour after.
    @Test(arguments: [
        (nil, nil, "Wood", "wood-medium"), ("red", "PU", "Wood", "wood-medium"), ("teal", nil, "Wood", "wood-medium"),
        ("wood-dark", nil, "Wood", "wood-dark"), ("wood-dark", "Wood", "PU", nil), ("wood-dark", "Wood", nil, nil),
        ("red", "PU", "PE", "red"), ("teal", nil, "DualTex", "teal"),
    ] as [(String?, String?, String?, String?)])
    func choosingAMaterialSetsTheColour(color: String?, before: String?, material: String?, after: String?) {
        var hold = hold(color, before)
        hold.make(of: material)
        #expect(hold.material == material && hold.color == after)
        #expect(hold.colorStillProposed == (color == after))
    }

    @Test func theMaterialItHasChangesNothing() {
        var same = hold("red", "Wood")
        same.make(of: "Wood")
        #expect(same == hold("red", "Wood"))
    }

    /// The source's look, the target's material before, and after.
    @Test(arguments: [
        ("wood-dark", "Wood", "PU", "Wood"), ("wood-dark", nil, "PU", "Wood"), ("blue", "PE", "Wood", "PE"),
        ("blue", nil, "Wood", nil), ("blue", "PE", "PU", "PU"), (nil, "PE", "Wood", "Wood"),
    ] as [(String?, String?, String?, String?)])
    func aCopiedLookFits(color: String?, source: String?, before: String?, after: String?) {
        var target = hold("red", before)
        target.takeColour(of: hold(color, source))
        #expect(target.color == color && target.material == after && !target.colorStillProposed)
    }

    @Test func paintingAWoodHoldBlueSendsBoth() async throws {
        let id = HoldBaseInstance.ids[0]
        let loaded = [PanelHold(
            id: id, x: 0.5, y: 0.5, radius: 0.02, shapePoints: nil, color: "wood-medium", hasProposedColor: false,
            category: "Hand", material: "Wood", handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false,
            revision: 1)]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded }, save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        HoldEditorSession(model: model, tools: nil).paintHold(id, "blue")
        let update = try #require(model.batch.updated.first)
        #expect(update.color == .some("blue") && update.material == .some(nil))
    }
}
