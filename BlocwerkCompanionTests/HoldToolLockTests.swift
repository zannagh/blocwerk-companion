import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// While an undo is under way the editor takes no edit and no save, on a wall and on a training photo, and the holds read
/// after it never take the place of one.
@MainActor
struct HoldToolLockTests {
    private let first = HoldDirectionPanel.first

    /// A wall's panel with a tool whose undo waits for the gate.
    private func wall(_ gate: AsyncGate) async -> HoldEditorSession {
        let panel = await HoldDirectionPanel.open([HoldDirectionPanel.hold()])
        let source = HoldToolSource(
            previewMerge: { _, _ in throw CancellationError() },
            merge: { _, _ in throw CancellationError() },
            previewSplit: { _, _ in throw CancellationError() },
            split: { _, _ in throw CancellationError() },
            undo: { _ in
                await gate.wait()
                return HoldToolUndo(reverted: true, error: nil)
            })
        let tools = HoldToolsModel(source: source)
        tools.last = HoldToolResult(batchId: UUID(), keptHoldId: first, otherHoldId: UUID(), movedBoulders: 0, flaggedForReview: 0)
        return HoldEditorSession(model: panel.model, tools: tools)
    }

    @Test func aWallsEditorIsLockedWhileAnUndoRuns() async {
        let gate = AsyncGate()
        let session = await wall(gate)
        session.choose(.remove)
        let undo = Task { await TrainingHoldSession.undo(session) }
        await gate.requested()

        #expect(session.isLocked && session.isToolBusy)
        session.tap(first, at: CGPoint(x: 0.5, y: 0.5))
        #expect(!session.model.hasChanges && session.removalId == nil && session.model.holds.count == 1)

        gate.release()
        await undo.value
        #expect(!session.isLocked)
    }

    @Test func theHoldsReadAfterAnUndoLeaveAnEditAlone() async {
        let gate = AsyncGate()
        let session = await wall(gate)
        let undo = Task { await TrainingHoldSession.undo(session) }
        await gate.requested()

        session.model.change(first) { $0.x = 0.42 }
        gate.release()
        await undo.value
        #expect(session.model.holds.first?.x == 0.42 && session.model.hasChanges)
    }

    @Test func aTrainingPhotosEditorIsLockedWhileAnUndoRuns() async throws {
        let photo = TrainingHoldSession(), gate = AsyncGate()
        let editing = await photo.open(photo.routes(.init(undoRefusal: "There is nothing to undo.", gate: gate)))
        let session = try #require(editing.session)
        let tools = try #require(session.tools)
        tools.last = HoldToolResult(
            batchId: UUID(), keptHoldId: session.model.holds[0].id, otherHoldId: UUID(), movedBoulders: 0, flaggedForReview: 0)
        session.choose(.remove)
        let undo = Task { await TrainingHoldSession.undo(session) }
        await gate.requested()

        #expect(session.isLocked)
        session.tap(session.model.holds[0].id, at: CGPoint(x: 0.1, y: 0.5))
        await session.save()
        #expect(!session.model.hasChanges && session.model.holds.count == 3)

        gate.release()
        await undo.value
        #expect(!session.isLocked)
    }
}
