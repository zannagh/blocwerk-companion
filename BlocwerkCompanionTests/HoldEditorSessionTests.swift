import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// What the editor's tools do with a tap or a drag, and that it is undone.
@MainActor
struct HoldEditorSessionTests {
    private let id = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!

    private func session() async -> HoldEditorSession {
        let loaded = [PanelHold(
            id: id, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: true, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return HoldEditorSession(model: model, tools: nil)
    }

    @Test func aDragIsOneStepAndASecondFingerTakesItBack() async {
        let session = await session()
        let model = session.model
        session.tap(id, at: .zero)
        #expect(!session.beginDrag(at: .zero, onPicked: false))
        #expect(session.beginDrag(at: CGPoint(x: 0.2, y: 0.5), onPicked: true))
        session.drag(to: CGPoint(x: 0.3, y: 0.5))
        session.drag(to: CGPoint(x: 0.4, y: 0.6))
        session.cancelDrag()
        #expect(!model.hasChanges)
        #expect(!model.history.canUndo)

        #expect(session.beginDrag(at: CGPoint(x: 0.2, y: 0.5), onPicked: true))
        session.drag(to: CGPoint(x: 0.3, y: 0.5))
        session.drag(to: CGPoint(x: 0.4, y: 0.6))
        session.endDrag()
        model.undo()
        #expect(!model.hasChanges)
        #expect(!model.history.canUndo)
        model.redo()
        #expect(abs((model.holds.first?.y ?? 0) - 0.6) < 0.000001)
    }

    @Test func undoPutsBackTheSameBatch() async {
        let session = await session()
        let model = session.model
        session.choose(.mark)
        session.tap(id, at: .zero)
        session.choose(.colour)
        session.paint = "red"
        session.tap(id, at: .zero)
        let edited = model.batch
        session.choose(.remove)
        session.tap(id, at: .zero)
        #expect(model.batch.deleted == [id])
        model.undo()
        #expect(model.batch == edited)
        session.choose(.add)
        session.addsFoot = true
        session.tap(nil, at: CGPoint(x: 0.7, y: 0.7))
        #expect(model.batch.added.first?.category == "Foot")
        #expect(!model.history.canRedo)
        model.undo()
        #expect(model.batch == edited)
        #expect(model.selectedId == nil)
    }

    @Test func theTitleNamesColourAndKind() {
        var hold = EditedHold(x: 0, y: 0, category: "Foot")
        #expect(HoldEditorText.title(hold) == "Foot hold")
        hold.color = "red"
        #expect(HoldEditorText.title(hold) == "Red foot hold")
    }
}
