import Foundation
import Testing
@testable import Blocwerk

/// Undo and redo of the unsaved edits of a panel.
@MainActor
struct HoldEditorHistoryTests {
    private let id = UUID(uuidString: "7A000000-0000-4000-8000-000000000001")!

    private func model() async -> HoldEditorModel {
        let loaded = [PanelHold(
            id: id, x: 0.2, y: 0.5, radius: 0.02, shapePoints: nil, color: "blue", hasProposedColor: true, category: "Hand",
            material: nil, handType: nil, isOnKickboard: false, needsReview: false, isVirtual: false)]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in loaded },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        await model.load()
        return model
    }

    /// Every kind of edit is undone back to the same batch and redone to the same batch.
    @Test func eachEditIsAStep() async {
        let model = await model()
        var batches = [model.batch]
        model.toggleMarked(id)
        batches.append(model.batch)
        model.change(id) { $0.color = "red" }
        batches.append(model.batch)
        model.add(x: 0.7, y: 0.7, look: NewHoldLook(category: "Foot"))
        batches.append(model.batch)
        model.delete(id)
        batches.append(model.batch)
        #expect(model.batch.deleted == [id] && model.batch.added.first?.category == "Foot")
        for batch in batches.dropLast().reversed() {
            model.undo()
            #expect(model.batch == batch)
        }
        #expect(!model.history.canUndo && !model.hasChanges)
        for batch in batches.dropFirst() {
            model.redo()
            #expect(model.batch == batch)
        }
        #expect(!model.history.canRedo)
    }

    @Test func aDragIsOneStepAndCanBeTakenBack() async {
        let model = await model()
        model.beginStep()
        model.change(id) { $0.x = 0.3 }
        model.change(id) { $0.x = 0.4 }
        model.cancelStep()
        #expect(!model.hasChanges && !model.history.canUndo)

        model.beginStep()
        model.change(id) { $0.x = 0.3 }
        model.change(id) { $0.x = 0.4 }
        model.endStep()
        model.undo()
        #expect(!model.hasChanges && !model.history.canUndo)
        model.redo()
        #expect(model.holds.first?.x == 0.4)
    }

    @Test func aStepWithoutAChangeLeavesNoTraceAndANewEditEndsRedo() async {
        let model = await model()
        model.beginStep()
        model.endStep()
        #expect(!model.history.canUndo)
        model.change(id) { $0.x = 0.3 }
        model.undo()
        #expect(model.history.canRedo)
        model.change(id) { $0.x = 0.4 }
        #expect(!model.history.canRedo)
    }

    @Test func anUndoneHoldIsNoLongerPicked() async {
        let model = await model()
        model.add(x: 0.7, y: 0.7)
        #expect(model.selected != nil)
        model.undo()
        #expect(model.selectedId == nil)
    }

    @Test func savingLoadingAndDiscardingEndTheHistory() async {
        let model = await model()
        model.change(id) { $0.category = "Foot" }
        model.discard()
        #expect(!model.history.canUndo)
        model.change(id) { $0.category = "Foot" }
        await model.save()
        #expect(!model.history.canUndo)
        model.change(id) { $0.category = "Hand" }
        await model.load()
        #expect(!model.history.canUndo)
    }
}
