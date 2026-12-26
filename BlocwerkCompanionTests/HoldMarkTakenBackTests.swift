import Foundation
import Testing
@testable import Blocwerk

/// A "Changed" mark the instance has (`markedChanged`, from 1.18.0 on) is taken back with the same press that sets one.
@MainActor
struct HoldMarkTakenBackTests {
    private typealias Panel = HoldDirectionPanel
    private let id = HoldDirectionPanel.first
    private let down = HoldDirection.pull.stored(dx: 0, dy: 1, radius: 0.05)

    private func open(
        marked: Bool? = true, readsOnce: Bool = false,
        save: (@Sendable (Int, PanelHoldBatch) throws -> PanelHoldOutcome)? = nil
    ) async -> Panel {
        await Panel.open([Panel.hold(needsReview: true, pull: down, markedChanged: marked)], readsOnce: readsOnce, save: save)
    }

    @Test func theInstanceSaysIt() throws {
        func read(_ more: String) throws -> PanelHold {
            try DocumentDecoder.decode(PanelHold.self, from: Data("""
                { "id": "\(id)", "x": 0.4, "y": 0.5, "radius": 0.03, "hasProposedColor": false, "category": "Hand",
                  "isOnKickboard": false, "needsReview": true, "isVirtual": false\(more) }
                """.utf8))
        }
        #expect(try read(#", "markedChanged": true"#).markedChanged == true)
        #expect(try read("").markedChanged == nil)
    }

    /// Before, the press marked it once more, which made the instance forget what was entered since.
    @Test func onePressTakesItBackAndForgetsNothing() async throws {
        let model = await open().model, hold = try #require(model.holds.first)
        #expect(model.isMarked(hold) && model.mark(of: hold) == .saved && !model.hasChanges)
        model.toggleMarked(id)
        #expect(!model.isMarked(hold) && model.mark(of: hold) == .takenBack && model.holds.first?.pull == down)
        #expect(try Panel.body(model.batch)
            == "{\"added\":[],\"deleted\":[],\"markedChanged\":[],\"markedUnchanged\":[\"\(WallPaths.id(id))\"],\"updated\":[]}")
        model.toggleMarked(id)
        #expect(model.isMarked(hold) && !model.hasChanges)
    }

    /// Without a mark, and from an instance that does not say, the press marks it as before.
    @Test(arguments: [false, nil] as [Bool?]) func elseThePressMarksIt(marked: Bool?) async throws {
        let model = await open(marked: marked).model, hold = try #require(model.holds.first)
        #expect(model.mark(of: hold) == (marked == nil ? .saved : HoldMark.none))
        model.toggleMarked(id)
        #expect(model.mark(of: hold) == .new && model.batch.markedChanged == [id] && model.batch.markedUnchanged.isEmpty)
    }

    @Test func theMarkToolShowsAndSaysIt() async {
        let session = await open().session, model = session.model
        #expect(model.allMarked == [id] && model.marked.isEmpty)
        session.choose(.mark)
        session.tap(id, at: .zero)
        #expect(model.allMarked.isEmpty && session.unsaved == [id])
        #expect(session.markNotice?.hasSuffix(HoldEditorText.takenBack) == true)
        session.undo()
        #expect(session.stepNotice?.text == "Undone: taking back a mark")
        #expect(!model.hasChanges && session.markNotice == nil)
        session.redo()
        #expect(model.batch.markedUnchanged == [id])
    }

    @Test func discardingAndRemovingLetItGo() async {
        let model = await open().model
        model.toggleMarked(id)
        model.discard()
        #expect(!model.hasChanges)
        model.toggleMarked(id)
        model.delete(id)
        #expect(model.batch.markedUnchanged.isEmpty && model.batch.deleted == [id])
    }

    @Test func afterTheSaveItIsNotMarked() async throws {
        let panel = await open(), model = panel.model
        model.toggleMarked(id)
        await model.save()
        let hold = try #require(model.holds.first)
        #expect(!model.hasChanges && model.mark(of: hold) != .takenBack)
        #expect(model.holds.first?.isMarkedChanged == false && model.original[id]?.isMarkedChanged == false)
    }

    /// The panel cannot be read after the stop: what the answer says is done is not sent again.
    @Test func aStopAfterItSendsItNoMore() async {
        let taken = id
        let model = await open(readsOnce: true) { _, _ in
            .stopped(PanelHoldStopped(message: "Stopped", saved: PanelHoldProgress(markedUnchanged: [taken])))
        }.model
        model.toggleMarked(id)
        await model.save()
        #expect(model.unmarked.isEmpty && !model.hasChanges && model.holds.first?.isMarkedChanged == false)
    }

    @Test func bothAnswersSayHowManyBouldersAreBack() throws {
        func saved(_ more: String) throws -> PanelHoldSaved {
            try DocumentDecoder.decode(PanelHoldSaved.self, from: Data(#"{"savedIds":{},"retired":[],"holds":[]\#(more)}"#.utf8))
        }
        func progress(_ more: String) throws -> PanelHoldProgress {
            try DocumentDecoder.decode(PanelHoldProgress.self, from: Data("""
                {"savedIds":{},"updated":[],"markedChanged":[],"deleted":[],"alreadyGone":[],"retired":[]\(more)}
                """.utf8))
        }
        #expect(try saved(#","restoredBoulders":2"#).restoredBoulders == 2 && saved("").restoredBoulders == nil)
        #expect(try progress(#","restoredBoulders":2"#).restoredBoulders == 2 && progress("").restoredBoulders == nil)
        #expect(HoldEditorText.saved(retired: [RetiredBoulder(id: id, name: "Edge")], restored: 1)
            == "Hold changes saved. 1 boulder lost a hold and is historic now: Edge. 1 boulder is no longer historic.")
    }

    @Test(arguments: [nil, 0, 2]) func theSaveSaysWhichBouldersAreBack(restored: Int?) async {
        let model = await open { _, _ in
            .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [], restoredBoulders: restored))
        }.model
        model.toggleMarked(id)
        await model.save()
        #expect(model.notice == (restored == 2 ? "Hold changes saved. 2 boulders are no longer historic." : "Hold changes saved."))
        #expect(model.isUsesOld == (restored == 2))
    }

    /// Whether the save ends at the stop or goes on after it, the boulders that came back are told, and once.
    @Test(arguments: [true, false]) func aSaveThatStoppedLaterSaysItToo(goesOn: Bool) async {
        let taken = id
        let landed = Panel.hold(needsReview: false, pull: down, revision: 5, markedChanged: false)
        let model = await open { count, _ in
            if count > 1 {
                return .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: []))
            }
            let done = PanelHoldProgress(stale: goesOn ? [taken] : nil, markedUnchanged: [taken], restoredBoulders: 1)
            return .stopped(PanelHoldStopped(message: "Stopped", saved: done, current: goesOn ? [landed] : nil))
        }.model
        model.toggleMarked(id)
        model.rename(id, to: "Jug")
        await model.save()
        #expect(model.notice?.hasSuffix("1 boulder is no longer historic.") == true && model.isUsesOld)
        #expect(model.notice.map(HoldEditorText.isSaved) == true)
        #expect(goesOn || (model.failure == "Stopped" && model.notice?.hasPrefix("Saved so far:") == true))
    }

    /// It landed without its answer: the revision it counted is ours, and it is not asked for once more.
    @Test func aLostAnswerIsNobodyElsesChange() async throws {
        let taken = id
        let landed = Panel.hold(name: "Jug", pull: down, revision: 5, markedChanged: false)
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
        #expect(model.batch.markedUnchanged == [id])
        model.change(id) { $0.color = "red" }
        await model.save()
        let sent = panel.batches.sent.withLock { $0 }
        #expect(sent.count == 3 && sent.last?.markedUnchanged.isEmpty == true)
        #expect(sent.last?.updated.first?.color == .some("red") && model.failure == nil && !model.hasChanges)
    }

    /// Our mark counts a revision also on a hold that detection had set to review; one on a marked hold does not.
    @Test(arguments: [(false, 5, false), (true, 5, true), (nil, 5, true), (nil, 4, false)] as [(Bool?, Int, Bool)])
    func whatAMarkCounts(marked: Bool?, revision: Int, isSomebodyElses: Bool) {
        let read = EditedHold(Panel.hold(needsReview: true, name: "Old", markedChanged: marked))
        var sent = read
        sent.name = "Jug"
        var unanswered = UnansweredHold()
        unanswered.add(sent, isMarked: true)
        let now = EditedHold(Panel.hold(needsReview: true, name: "Old", revision: revision, markedChanged: marked))
        #expect(unanswered.isPutBack(sent, read: read, now: now) == isSomebodyElses)
    }
}
