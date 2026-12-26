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

    @Test func aToolsHintGoesWithTheTool_AndWhatASaveDidStays() async {
        let session = await session()
        let model = session.model
        for (hint, stays) in [(HoldEditorSession.startOnHold, false), (HoldEditorText.saved(retired: []), true)] {
            for change in [{ session.choose(.copy) }, { session.outlineTool = .eraser }] {
                model.notice = hint
                change()
                #expect(model.notice == (stays ? hint : nil))
            }
        }
    }

    @Test func undoPutsBackTheSameBatch() async {
        let session = await session()
        let model = session.model
        session.choose(.mark)
        session.tap(id, at: .zero)
        session.choose(.colour)
        session.tap(id, at: .zero)
        #expect(model.batch.updated.isEmpty)
        session.paint = HoldPaint(color: "red")
        session.tap(id, at: .zero)
        let edited = model.batch
        session.choose(.remove)
        session.tap(id, at: .zero)
        // Which boulders use it is not known, so it is asked first.
        session.confirmRemoval()
        #expect(model.batch.deleted == [id])
        model.undo()
        #expect(model.batch == edited)
        session.choose(.add)
        session.newHold.category = "Foot"
        session.tap(nil, at: CGPoint(x: 0.7, y: 0.7))
        #expect(model.batch.added.first?.category == "Foot")
        #expect(!model.history.canRedo)
        model.undo()
        #expect(model.batch == edited)
        #expect(model.selectedId == nil)
    }

    /// The first hold gives colour and grip type, the others take them, each as one step; a foothold only the colour.
    @Test func theLookIsCopied() async {
        let session = await session(), model = session.model
        model.change(id) { $0.handType = "Jug" }
        model.add(x: 0.6, y: 0.5)
        model.add(x: 0.8, y: 0.5, look: NewHoldLook(category: "Foot"))
        let hand = model.holds[1].id, foot = model.holds[2].id
        session.choose(.copy)
        #expect(HoldEditorTool.bar(active: .copy)[3] == .copy && HoldEditorTool.bar(active: .select)[3] == .colour)
        session.tap(nil, at: .zero)
        #expect(session.lookSource == nil)
        for tapped in [id, id, hand, foot] {
            session.tap(tapped, at: .zero)
        }
        #expect(session.lookSource?.id == id)
        #expect(model.holds.map(\.color) == ["blue", "blue", "blue"])
        #expect(model.holds.map(\.handType) == ["Jug", "Jug", nil])
        #expect(!model.holds[1].colorStillProposed && model.holds[0].colorStillProposed)
        session.undo()
        #expect(model.holds[2].color == nil && model.holds[1].color == "blue")
        session.choose(.colour)
        #expect(session.lookSource == nil)
    }

    /// A finger moves the hold while its name's field has the keyboard, and a second one takes that back.
    @Test func aTypedNameIsAStepOfItsOwn() async {
        let session = await session(), model = session.model, x = model.holds[0].x
        model.selectedId = id
        for text in ["B", "Bi", "Big"] {
            model.rename(id, to: text)
        }
        #expect(model.history.canUndo)
        #expect(session.beginDrag(at: CGPoint(x: x, y: 0.5), onPicked: true))
        session.drag(to: CGPoint(x: x + 0.1, y: 0.5))
        session.cancelDrag()
        #expect(model.selected?.name == "Big" && model.selected?.x == x)
        model.rename(id, to: "Bigger")
        session.paintHold(id, "red")
        session.undo()
        #expect(model.selected?.color == "blue" && model.selected?.name == "Bigger")
        session.undo()
        #expect(model.selected?.name == "Big")
        session.undo()
        #expect(model.selected?.name == nil && !model.history.canUndo)
    }

    /// "Keep" on the card sends the same colour as no longer proposed, and is one step.
    @Test func aProposedColourIsKept() async throws {
        let session = await session(), model = session.model
        let hold = try #require(model.holds.first)
        #expect(hold.colorStillProposed)
        session.paintHold(hold.id, hold.color)
        let sent = try #require(model.batch.updated.first)
        #expect(sent.color == .some("blue") && !sent.colorStillProposed)
        #expect(model.batch.updated.count == 1)
        session.undo()
        #expect(model.holds.first?.colorStillProposed == true)
        #expect(!model.hasChanges && !model.history.canUndo)
    }

    @Test func aNameFitsTheInstance() {
        let flag = "🇦🇹"
        #expect(EditedHold.name(typed: String(repeating: flag, count: 64)) == String(repeating: flag, count: 16))
        #expect(EditedHold.name(typed: " " + String(repeating: "a", count: 70))?.count == 64)
    }

    /// No number for a hold that was not counted, and none once boulders may use other holds: read again (as after a cut, a
    /// join, their undo or a re-detect).
    @Test func aHoldSaysHowManyBouldersUseIt() async {
        let session = await session(), model = session.model, other = UUID()
        #expect(model.uses == nil)
        model.know(HoldUses(counts: [id: 2], known: [id, other]))
        #expect(model.uses?.of(id).map(HoldEditorText.uses) == "Used by 2 boulders")
        #expect(model.uses?.of(other).map(HoldEditorText.uses) == "No boulder uses it")
        #expect(model.uses?.of(UUID()) == nil)
        await session.toolMadeChange()
        #expect(model.uses == nil && model.isUsesOld)
        model.know(HoldUses(counts: [id: 2], known: [id]))
        #expect(model.uses == nil)
    }

    @Test func besideThePhotoNothingIsAdded() async {
        let session = await session()
        session.choose(.add)
        for point in [CGPoint(x: -0.01, y: 0.5), CGPoint(x: 0.5, y: 1.2)] {
            session.tap(nil, at: point)
        }
        #expect(!session.model.hasChanges)
        session.tap(nil, at: CGPoint(x: 1, y: 0))
        #expect(session.model.batch.added.count == 1)
    }

    /// Undo, or another tool, while a finger still drags: the rest of that drag moves nothing.
    @Test(arguments: [true, false])
    func whatInterruptsADragEndsIt(byUndo: Bool) async {
        let session = await session()
        let model = session.model
        model.selectedId = id
        #expect(session.beginDrag(at: CGPoint(x: 0.2, y: 0.5), onPicked: true))
        session.drag(to: CGPoint(x: 0.3, y: 0.5))
        if byUndo {
            session.undo()
        } else {
            session.choose(.mark)
        }
        let batch = model.batch
        #expect(model.hasChanges != byUndo)
        session.drag(to: CGPoint(x: 0.6, y: 0.5))
        session.endDrag()
        #expect(model.batch == batch)
        #expect(model.history.canUndo != byUndo)
    }

    @Test func theSecondHoldIsNeverTheFirstAgain() {
        let first = EditedHold(x: 0.4, y: 0.5), second = EditedHold(x: 0.41, y: 0.5)
        var state = HoldStageState(holds: [first, second])
        #expect(state.tappable.count == 2)
        state.toolStep = .pickingSecond(first.id)
        #expect(state.tappable.map(\.id) == [second.id])
    }

    @Test func theCardsLineSaysThatAHoldWasChanged() {
        var hold = EditedHold(x: 0, y: 0)
        #expect(HoldEditorText.about(hold, uses: nil) == nil)
        #expect(HoldEditorText.about(hold, uses: nil, mark: .new) == "Changed on save")
        #expect(HoldEditorText.about(hold, uses: nil, mark: .saved) == "Marked as changed")
        #expect(HoldEditorText.about(hold, uses: nil, mark: .takenBack) == "Mark taken back on save")
        #expect(HoldEditorText.about(hold, uses: 1, mark: .new) == "Used by 1 boulder · Changed on save")
        hold.name = "Big"
        #expect(HoldEditorText.about(hold, uses: 2, mark: .saved) == "Hand hold · Used by 2 boulders · Marked as changed")
    }

    @Test func theTitleNamesColourAndKind() {
        var hold = EditedHold(x: 0, y: 0, category: "Foot")
        #expect(HoldEditorText.title(hold) == "Foot hold")
        hold.color = "red"
        #expect(HoldEditorText.title(hold) == "Red foot hold")
    }
}
