import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// "Load the newest labels": one load at a time, with the editor locked until the labels are there.
@MainActor
struct TrainingNewestLabelsTests {
    private let photo = TrainingHoldSession()

    @Test func theEditorIsLockedUntilTheyAreThereAndASecondCallDoesNothing() async throws {
        let editing = await photo.open(nil)
        let session = try #require(editing.session)
        let gate = AsyncGate()
        photo.service.state.withLock { $0.draftGate = gate }
        let reads = photo.service.state.withLock { $0.drafts }
        let load = Task { await editing.loadNewest() }
        await gate.requested()

        #expect(session.isLocked)
        session.choose(.add)
        session.tap(nil, at: CGPoint(x: 0.5, y: 0.5))
        #expect(!session.model.hasChanges)
        await editing.loadNewest()

        gate.release()
        await load.value
        #expect(editing.session !== session && editing.session?.isLocked == false)
        // The new holder's read, and the new editor's none: one load.
        #expect(photo.service.state.withLock { $0.drafts } == reads + 1)
    }

    @Test func aLoadThatFailsUnlocksTheEditor() async throws {
        let editing = await photo.open(nil)
        let session = try #require(editing.session)
        photo.service.state.withLock { $0.failsDrafts = true }
        await editing.loadNewest()
        #expect(editing.session === session && !session.isLocked && editing.failure != nil)
    }

    @Test func anUndoThatFailsUnlocksTheEditor() async throws {
        let editing = await photo.open(photo.routes(.init(undoError: .status(502))))
        #expect(try await TrainingHoldSession.join(editing))
        let session = try #require(editing.session)
        await TrainingHoldSession.undo(session)
        #expect(!session.isLocked && editing.holder?.isStale == true)
    }
}
