import Foundation
import Testing
@testable import Blocwerk

/// A hold marked as changed loses its pull and squeeze on the instance, and those set for the new one have to get there.
@MainActor
struct HoldMarkedDirectionTests {
    private typealias Panel = HoldDirectionPanel
    private let id = HoldDirectionPanel.first
    private let down = HoldDirection.pull.stored(dx: 0, dy: 1, radius: 0.05)
    private let axis = HoldDirection.squeeze.stored(dx: 1, dy: 0, radius: 0.05)

    private func open(
        readsOnce: Bool = false, save: (@Sendable (Int, PanelHoldBatch) throws -> PanelHoldOutcome)? = nil
    ) async -> Panel {
        await Panel.open([Panel.hold(pull: down, squeeze: axis)], readsOnce: readsOnce, save: save)
    }

    /// A jug pulled down, replaced by another jug pulled down.
    @Test func theSameDirectionSetAgainIsSent() async throws {
        let panel = await open(), model = panel.model
        model.toggleMarked(id)
        #expect(model.holds.first?.pull == nil && model.holds.first?.squeeze == nil)
        #expect(model.batch.updated.isEmpty && model.batch.markedChanged == [id] && model.batch.count == 1)
        model.selectedId = id
        panel.session.startDirectionPick(.pull)
        panel.session.setPull(dx: 0, dy: 1)
        #expect(model.holds.first?.pull == down)
        let update = try #require(model.batch.updated.first)
        #expect(update.pull == .some(down) && update.squeeze == nil && model.batch.markedChanged == [id])
    }

    @Test func aDirectionGivenBeforeTheMarkStays() async throws {
        let model = await open().model
        let up = HoldDirection.pull.stored(dx: 0, dy: -1, radius: 0.05)
        model.change(id) { $0.pull = up }
        model.toggleMarked(id)
        #expect(model.holds.first?.pull == up && model.holds.first?.squeeze == nil)
        #expect(try #require(model.batch.updated.first).pull == .some(up))
    }

    @Test func withoutTheMarkTheyAreBack() async {
        let panel = await open(), model = panel.model, session = panel.session
        model.toggleMarked(id)
        session.undo()
        #expect(session.stepNotice?.text == "Undone: marking a hold as changed")
        #expect(model.holds.first?.pull == down && model.holds.first?.squeeze == axis && !model.hasChanges)
        model.toggleMarked(id)
        model.toggleMarked(id)
        #expect(model.holds.first?.pull == down && model.holds.first?.squeeze == axis && !model.hasChanges)
    }

    /// The panel cannot be read after the stop: the mark is done, and nothing is left to send.
    @Test func afterAStopThatMarkedItNothingIsSentAgain() async {
        let taken = id
        let panel = await open(readsOnce: true) { _, _ in
            .stopped(PanelHoldStopped(message: "Stopped", saved: PanelHoldProgress(markedChanged: [taken])))
        }
        panel.model.toggleMarked(id)
        await panel.model.save()
        #expect(panel.model.marked.isEmpty && panel.model.batch.isEmpty && panel.model.holds.first?.pull == nil)
    }

    /// The mark landed without its answer, then the hold is edited once more: the pull that is gone is our own doing, and the
    /// new edit goes on.
    @Test func aPullForgottenByOurUnansweredMarkIsNobodyElses() async throws {
        let taken = id
        let landed = Panel.hold(needsReview: true, name: "Jug", revision: 5)
        let panel = await open { count, _ in
            switch count {
            case 1: throw URLError(.networkConnectionLost)
            case 2: .stopped(PanelHoldStopped(message: "Stale", saved: PanelHoldProgress(stale: [taken]), current: [landed]))
            default: .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: []))
            }
        }
        let model = panel.model
        model.toggleMarked(id)
        model.rename(id, to: "Jug")
        await model.save()
        model.change(id) { $0.color = "red" }
        await model.save()
        #expect(model.failure == nil && !model.hasChanges)
        let last = try #require(panel.batches.sent.withLock { $0.last })
        #expect(last.updated.first?.color == .some("red") && last.updated.first?.pull == nil)
        #expect(last.updated.first?.expectedRevision == 5)
    }

    /// Update, mark, and the pull written once more after it: three revisions, all ours.
    @Test func aPullWrittenAgainAfterTheMarkCountsAsOurs() {
        let read = EditedHold(Panel.hold(pull: down))
        var sent = read
        sent.name = "Jug"
        var unanswered = UnansweredHold()
        unanswered.add(sent, isMarked: true, isDirected: true)
        var now = read
        now.revision = 6
        #expect(!unanswered.isPutBack(sent, read: read, now: now))
        now.revision = 7
        #expect(unanswered.isPutBack(sent, read: read, now: now))
    }

    /// The instance stores an axis with one sign.
    @Test func aSqueezeIsTurnedAsTheInstanceTurnsIt() {
        #expect(HoldDirection.squeeze.stored(dx: -1, dy: 0, radius: 0.05) == axis)
        let vertical = HoldDirection.squeeze.stored(dx: 0, dy: -1, radius: 0.05)
        #expect(vertical.dx == 0 && vertical.dx.sign == .plus && vertical.dy > 0)
        let slanted = HoldDirection.squeeze.stored(dx: -3, dy: 4, radius: 0.05)
        #expect(slanted.dx > 0 && slanted.dy < 0)
        #expect(HoldDirection.pull.stored(dx: -1, dy: 0, radius: 0.05).dx < 0)
    }
}
