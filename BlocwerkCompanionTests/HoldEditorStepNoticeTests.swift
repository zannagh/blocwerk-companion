import CoreGraphics
import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// What undo and redo say in the editor, and where the photo goes.
@MainActor
struct HoldEditorStepNoticeTests {
    private let id = HoldBaseInstance.ids[0]

    private func session() async -> HoldEditorSession {
        HoldEditorSession(model: await HoldBaseInstance().model(), tools: nil)
    }

    private func isAt(_ session: HoldEditorSession, _ x: Double, _ y: Double) -> Bool {
        let spot = session.lastStep?.spot ?? .zero
        return abs(spot.x - x) < 1e-9 && abs(spot.y - y) < 1e-9
    }

    @Test func undoAndRedoNameTheEditAndGoToItsPlace() async {
        let session = await session()
        session.model.change(id) { ($0.x, $0.y) = (0.7, 0.8) }
        session.undo()
        #expect(session.stepNotice?.text == "Undone: moving a hold" && isAt(session, 0.2, 0.5))
        session.redo()
        #expect(session.stepNotice?.text == "Redone: moving a hold" && isAt(session, 0.7, 0.8))
        #expect(session.model.selectedId == nil)
    }

    /// Where the hold is not there, the photo goes to its other place.
    @Test func aRemovedHoldAnAddedOneAndAMarkHaveAPlace() async {
        let session = await session(), model = session.model
        model.delete(id)
        session.undo()
        #expect(session.stepNotice?.text == "Undone: removing a hold" && isAt(session, 0.2, 0.5))
        session.redo()
        #expect(session.stepNotice?.text == "Redone: removing a hold" && isAt(session, 0.2, 0.5))
        model.add(x: 0.9, y: 0.1)
        session.undo()
        #expect(session.stepNotice?.text == "Undone: adding a hold" && isAt(session, 0.9, 0.1))
        session.redo()
        #expect(session.stepNotice?.text == "Redone: adding a hold" && isAt(session, 0.9, 0.1))
        model.toggleMarked(HoldBaseInstance.ids[2])
        session.undo()
        #expect(session.stepNotice?.text == "Undone: marking a hold as changed" && isAt(session, 0.6, 0.5))
    }

    @Test func theWordsGoWithWhateverIsDoneNext() async {
        let session = await session(), model = session.model
        let next: [() -> Void] = [
            { model.change(HoldBaseInstance.ids[1]) { $0.color = "blue" } }, { model.toggleMarked(HoldBaseInstance.ids[1]) },
            { session.choose(.mark) }, { session.outlineTool = .brush }, { session.tap(nil, at: .zero) },
            { model.selectedId = HoldBaseInstance.ids[2] }, { model.beginStep() },
            {
                model.beginStep()
                model.cancelStep()
            },
            { session.endStepNotice() },
        ]
        for act in next {
            model.change(id) { $0.x += 0.01 }
            session.undo()
            #expect(session.stepNotice != nil)
            act()
            #expect(session.stepNotice == nil)
            model.endStep()
            session.choose(.select)
        }
    }

    /// The hold that was picked during the undo is picked again: the old words do not come back.
    @Test func pickingTheHoldAgainDoesNotBringTheWordsBack() async {
        let session = await session(), model = session.model
        for other in [HoldBaseInstance.ids[1], nil] {
            model.selectedId = id
            model.change(id) { $0.x += 0.01 }
            session.undo()
            #expect(session.stepNotice != nil)
            model.selectedId = other
            #expect(session.stepNotice == nil)
            model.selectedId = id
            #expect(session.stepNotice == nil)
        }
    }

    /// A save, a discard and a new load end the history; the edits after it do not count up to the old words again.
    @Test func editsAfterTheHistoryEndedDoNotBringTheWordsBack() async {
        let session = await session(), model = session.model
        let ends: [() async -> Void] = [{ await session.save() }, { model.discard() }, { await model.load() }]
        for end in ends {
            // Nothing is picked throughout, so that only the count of steps can tell.
            model.change(id) { $0.x += 0.01 }
            model.change(id) { $0.x += 0.01 }
            session.undo()
            #expect(session.stepNotice != nil)
            await end()
            #expect(session.stepNotice == nil && !model.history.canUndo)
            for _ in 0..<12 {
                model.change(id) { $0.x += 0.01 }
                #expect(session.stepNotice == nil)
            }
            model.discard()
        }
    }

    @Test func theSameWordsTwiceAreNewsTwice_AndNothingToUndoSaysNothing() async {
        let session = await session()
        session.undo()
        #expect(session.stepNotice == nil)
        session.model.change(id) { $0.x = 0.3 }
        session.model.change(id) { $0.x = 0.4 }
        session.undo()
        let first = session.stepNotice
        session.undo()
        #expect(session.stepNotice?.text == first?.text && session.stepNotice?.id != first?.id)
        #expect(session.model.notice == nil)
    }

    /// The stage shows the photo 800 points wide in 400: what is beside it comes into sight, without zooming.
    @Test func thePhotoMovesOnlyForASpotOutOfSight() async {
        let stage = HoldStageView(session: await session())
        stage.frame = CGRect(x: 0, y: 0, width: 400, height: 800)
        let photo = UIGraphicsImageRenderer(size: CGSize(width: 100, height: 100)).image { _ in }
        func show(_ state: HoldStageState) {
            stage.show(photo, state)
            stage.layoutIfNeeded()
        }
        func state(_ step: Int, x: Double, covered: CGFloat = 0) -> HoldStageState {
            let notice = HoldStepNotice(id: step, text: "", spot: CGPoint(x: x, y: 0.5), steps: 0, picks: 0)
            return HoldStageState(step: notice, obscuredBottom: covered)
        }
        show(HoldStageState())
        let opened = stage.viewport
        show(state(1, x: 0.5))
        #expect(stage.viewport == opened && stage.flightTarget == nil)
        for (step, x, covered) in [(2, 0.05, CGFloat(0)), (3, 0.5, 500)] {
            show(state(step, x: x, covered: covered))
            let there = stage.flightTarget ?? stage.viewport
            let spot = there?.screen(CGPoint(x: x, y: 0.5)) ?? .zero
            #expect(spot.x > 0 && spot.x < 400 && spot.y > 0 && spot.y < 800 - covered)
            #expect(there?.zoom == opened?.zoom)
            stage.settle()
        }
    }
}
