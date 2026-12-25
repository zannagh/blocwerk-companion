import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The "Name" tool: its place in the bar, what stays picked, and typing on the way from hold to hold.
@MainActor
struct HoldNameToolTests {
    private let first = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!
    private let second = UUID(uuidString: "7A000000-0000-4000-8000-000000000002")!

    private func session() async -> HoldEditorSession {
        let loaded = [(first, 0.2), (second, 0.8)].map { id, x in
            PanelHold(
                id: id, x: x, y: 0.5, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: false, category: "Hand",
                material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false,
                change: PanelHoldChange(kind: .moved, text: "Moved 6 cm"))
        }
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return HoldEditorSession(model: model, tools: nil, store: UserDefaults(suiteName: UUID().uuidString)!)
    }

    private func name(of id: UUID, in session: HoldEditorSession) -> String? {
        session.model.holds.first { $0.id == id }?.name
    }

    @Test func itTakesSelectsPlaceAmongFiveTools() {
        #expect(HoldEditorTool.bar(active: .name) == [.name, .add, .shape, .colour, .mark])
        #expect(HoldEditorTool.bar(active: .add) == [.select, .add, .shape, .colour, .mark])
        #expect(HoldEditorTool.select.relatives == [.select, .name])
        #expect(HoldEditorTool.name.relatives == [.select, .name])
        #expect(HoldEditorTool.select.hasRelatives)
    }

    @Test func thePickedHoldStaysPickedBetweenSelectAndName_WithoutCardOrDrag() async {
        let session = await session()
        session.tap(first, at: .zero)
        session.choose(.name)
        #expect(session.model.selectedId == first)
        #expect(session.carded == nil)
        #expect(!session.beginDrag(at: CGPoint(x: 0.2, y: 0.5), onPicked: true))
        session.tap(second, at: .zero)
        session.choose(.select)
        #expect(session.model.selectedId == second)
        session.choose(.name)
        session.tap(nil, at: .zero)
        #expect(session.model.selectedId == nil)
    }

    @Test func eachHoldsNameIsItsOwnStepOfUndo() async {
        let session = await session(), model = session.model
        session.choose(.name)
        session.tap(first, at: .zero)
        model.rename(first, to: "Jug")
        model.rename(first, to: "Jugs")
        session.tap(second, at: .zero)
        model.rename(second, to: "Cr")
        model.rename(second, to: "Crimp")
        #expect(name(of: first, in: session) == "Jugs" && name(of: second, in: session) == "Crimp")
        session.undo()
        #expect(name(of: first, in: session) == "Jugs" && name(of: second, in: session) == nil)
        session.undo()
        #expect(!model.hasChanges && !model.history.canUndo)
    }

    /// Looking at another hold without typing there, then back: that is a new visit.
    @Test func comingBackToAHoldIsAStepOfItsOwn() async {
        let session = await session(), model = session.model
        session.choose(.name)
        session.tap(first, at: .zero)
        model.rename(first, to: "Jug")
        session.tap(second, at: .zero)
        session.tap(first, at: .zero)
        model.rename(first, to: "Jug left")
        session.undo()
        #expect(name(of: first, in: session) == "Jug")
    }

    @Test func everyNameShowsUnderName_AndTheLayerStaysOff() async {
        let session = await session()
        session.layers.names = false
        #expect(!session.showsNames)
        session.choose(.name)
        #expect(session.showsNames && !session.layers.names)
        session.choose(.select)
        #expect(!session.showsNames)
    }

    @Test func theWalkStaysWithName_AndStillChoosesSelectFromShape() async {
        let session = await session()
        session.show(.changes)
        session.choose(.name)
        session.walk(1)
        #expect(session.tool == .name && session.model.selectedId != nil)
        session.choose(.shape)
        session.walk(1)
        #expect(session.tool == .select)
    }

    /// A new link copies the look of one hold to the other on the instance.
    @Test func backFromTheLinksTheHoldsAreReadAgain_ButNotOverAnEdit() async {
        let instance = LinkedInstance()
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { [first] _ in
                await MainActor.run {
                    instance.meanwhile()
                    return [PanelHold(
                        id: first, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: instance.colour, hasProposedColor: false,
                        category: "Hand", material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)]
                }
            },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        let session = HoldEditorSession(model: model, tools: nil, store: UserDefaults(suiteName: UUID().uuidString)!)
        session.tap(first, at: .zero)
        let age = model.usesAge
        instance.colour = "red"
        await session.readAfterLinks()
        #expect(model.holds.first?.color == "red" && !model.hasChanges && model.selectedId == first)
        #expect(model.isUsesOld && model.usesAge > age)
        instance.colour = "green"
        instance.meanwhile = { model.rename(self.first, to: "Jug") }
        await session.readAfterLinks()
        #expect(model.holds.first?.color == "red" && model.holds.first?.name == "Jug" && model.hasChanges)
        // Edited and settled before the read is back: nothing is unsaved, but the read is the older one.
        instance.meanwhile = {
            model.rename(self.first, to: "Jugs")
            model.discard()
        }
        model.discard()
        await session.readAfterLinks()
        #expect(model.holds.first?.color == "red" && !model.hasChanges)
    }

    @Test func linkingNeedsASecondPhotoAndNothingUnsaved() async {
        let session = await session()
        #expect(!HoldEditorSession.offersLinks(photos: 1) && HoldEditorSession.offersLinks(photos: 2))
        #expect(session.mayLeaveForLinks)
        session.model.rename(first, to: "Jug")
        #expect(!session.mayLeaveForLinks)
    }
}

/// What the instance has after the links were changed, and what the reader does while it is read.
@MainActor
private final class LinkedInstance {
    var colour = "blue"
    var meanwhile: () -> Void = {}
}
