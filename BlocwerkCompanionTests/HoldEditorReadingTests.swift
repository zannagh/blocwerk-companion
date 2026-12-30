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

    @Test func aFirstReadThatFailsKeepsTheEditorLockedUntilOneWorks() async {
        let reads = Reads()
        reads.fails.withLock { $0 = true }
        let session = session(reads)
        await session.readFirst().value
        #expect(session.isUnread && session.isLocked && !session.isReadingChange)
        tapToAdd(session)
        #expect(!session.model.hasChanges)

        reads.fails.withLock { $0 = false }
        await session.readFirst().value
        #expect(!session.isUnread && !session.isLocked && session.model.holds.count == 1)
    }

    @Test func thePickedHoldsCardAndTheHighlightStayWhileItReads() async {
        let reads = Reads()
        let session = session(reads)
        await session.readFirst().value
        session.tap(HoldDirectionPanel.first, at: CGPoint(x: 0.5, y: 0.5))
        session.show(.missing)
        let gate = AsyncGate()
        reads.gate.withLock { $0 = gate }
        let read = session.readAfterRedetect()
        await gate.requested()
        #expect(session.isLocked && session.carded?.id == HoldDirectionPanel.first && session.isHighlighting)

        gate.release()
        await read.value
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

    /// What is on screen: the cropped photo's session, until another one is opened.
    private final class Screen {
        var current: HoldEditorSession?
        var opened = 0
    }

    private func reopen(_ cropped: HoldEditorSession, on screen: Screen, gate: AsyncGate) -> Task<Void, Never> {
        cropped.holdForReopen(
            isCurrent: { screen.current === cropped }, read: { await gate.wait() }, open: { screen.opened += 1 })
    }

    @Test func theOldPhotosSessionIsLockedUntilTheReopenIsOver() async {
        let session = session(Reads()), screen = Screen(), gate = AsyncGate()
        await session.readFirst().value
        screen.current = session
        let reopen = reopen(session, on: screen, gate: gate)
        #expect(session.isLocked)
        await gate.requested()
        tapToAdd(session)
        #expect(!session.model.hasChanges)

        gate.release()
        await reopen.value
        #expect(!session.isLocked && screen.opened == 1)
    }

    @Test func aPhotoOpenedDuringTheReadIsNotReplaced() async {
        let session = session(Reads()), other = self.session(Reads()), screen = Screen(), gate = AsyncGate()
        screen.current = session
        let reopen = reopen(session, on: screen, gate: gate)
        await gate.requested()
        screen.current = other

        gate.release()
        await reopen.value
        #expect(screen.opened == 0)
    }
}
