import CoreGraphics
import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The reads that replace a wall panel's holds: the editor is locked while each is under way and open again after it, also
/// after one that failed.
@MainActor
struct HoldEditorReadingTests {
    /// A source whose reads wait for the gate, and fail when told.
    private final class Reads: Sendable {
        let gate = Mutex<AsyncGate?>(nil)
        let fails = Mutex(false)
    }

    private func session(_ reads: Reads) -> HoldEditorSession {
        let holds = [HoldDirectionPanel.hold()]
        let model = HoldEditorModel(panelId: UUID(), source: PanelHoldSource(
            load: { _ in
                await reads.gate.withLock { $0 }?.wait()
                if reads.fails.withLock({ $0 }) {
                    throw URLError(.notConnectedToInternet)
                }
                return holds
            },
            save: { _, _ in .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [])) }))
        return HoldEditorSession(model: model, tools: nil, store: UserDefaults(suiteName: UUID().uuidString)!)
    }

    private func tapToAdd(_ session: HoldEditorSession) {
        session.choose(.add)
        session.tap(nil, at: CGPoint(x: 0.2, y: 0.2))
    }

    @Test func nothingIsAddedBeforeThePanelsHoldsAreThere() async {
        let reads = Reads(), gate = AsyncGate()
        reads.gate.withLock { $0 = gate }
        let session = session(reads)
        let read = session.readFirst()
        #expect(session.isLocked)
        await gate.requested()
        tapToAdd(session)
        #expect(!session.model.hasChanges)

        gate.release()
        await read.value
        #expect(!session.isLocked && session.model.holds.count == 1)
    }

    @Test func aFirstReadThatFailsUnlocksTheEditor() async {
        let reads = Reads()
        reads.fails.withLock { $0 = true }
        let session = session(reads)
        await session.readFirst().value
        #expect(!session.isLocked && session.model.failure != nil)
    }

    @Test func theReadAfterARedetectLocksAndLeavesAnEditAlone() async {
        let reads = Reads()
        let session = session(reads)
        await session.readFirst().value
        let gate = AsyncGate()
        reads.gate.withLock { $0 = gate }
        let read = session.readAfterRedetect()
        #expect(session.isLocked)
        await gate.requested()
        session.model.change(HoldDirectionPanel.first) { $0.x = 0.42 }

        gate.release()
        await read.value
        #expect(!session.isLocked && session.model.holds.first?.x == 0.42)
    }

    @Test func aReadAfterARedetectThatFailsUnlocksTheEditor() async {
        let reads = Reads()
        let session = session(reads)
        await session.readFirst().value
        reads.fails.withLock { $0 = true }
        await session.readAfterRedetect().value
        #expect(!session.isLocked && session.model.failure != nil)
    }

    @Test func theOldPhotosSessionIsLockedUntilTheReopenIsOver() async {
        let session = session(Reads())
        await session.readFirst().value
        let gate = AsyncGate()
        let reopen = session.holdForReopen { await gate.wait() }
        #expect(session.isLocked)
        await gate.requested()
        tapToAdd(session)
        #expect(!session.model.hasChanges)

        // A reopen that opened nothing leaves this one as the editor.
        gate.release()
        await reopen.value
        #expect(!session.isLocked)
    }
}
