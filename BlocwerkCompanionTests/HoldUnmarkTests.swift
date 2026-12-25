import Foundation
import Testing
@testable import Blocwerk

/// Taking back a "Changed" mark that was read.
@MainActor
struct HoldUnmarkTests {
    private typealias Panel = HoldDirectionPanel
    private let id = HoldDirectionPanel.first
    private let other = HoldDirectionPanel.second

    private func open(
        readsOnce: Bool = false, save: (@Sendable (Int, PanelHoldBatch) throws -> PanelHoldOutcome)? = nil
    ) async -> Panel {
        await Panel.open(
            [Panel.hold(needsReview: true, change: PanelHoldChange(kind: .changed, text: "Marked as changed")),
             Panel.hold(other, x: 0.8)],
            readsOnce: readsOnce, save: save)
    }

    private nonisolated static var saved: PanelHoldOutcome {
        .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: []))
    }

    @Test func aPressTakesItBackAndAnotherKeepsItAsRead() async throws {
        let panel = await open(), model = panel.model, session = panel.session
        #expect(model.isShownMarked(id) && !model.hasChanges)
        model.toggleMarked(id)
        #expect(!model.isShownMarked(id) && model.batch.markedUnchanged == [id] && model.batch.markedChanged.isEmpty)
        #expect(model.batch.count == 1 && session.unsaved == [id])
        let body = try Panel.body(model.batch)
        #expect(body.contains("\"markedUnchanged\":[\"\(WallPaths.id(id))\"]"))
        let hold = try #require(model.holds.first)
        #expect(HoldEditorText.about(hold, uses: nil, isMarked: false, isTakenBack: true) == nil)
        #expect(EditorHighlight.changes(model.holds, takenBack: [id]).chips.flatMap(\.lines.values) == ["Mark taken back"])
        model.toggleMarked(id)
        #expect(model.isShownMarked(id) && !model.hasChanges && model.batch.markedUnchanged.isEmpty)
    }

    @Test func itIsAStepOfUndo_DiscardAndRemovalTakeItAway() async {
        let panel = await open(), model = panel.model, session = panel.session
        model.toggleMarked(id)
        session.undo()
        #expect(!model.hasChanges && session.stepNotice?.text == "Undone: taking back a mark")
        session.redo()
        #expect(model.unmarked == [id] && session.stepNotice?.text == "Redone: taking back a mark")
        model.discard()
        #expect(model.unmarked.isEmpty && !model.hasChanges)
        model.toggleMarked(id)
        model.delete(id)
        #expect(model.unmarked.isEmpty && model.batch.deleted == [id] && model.batch.markedUnchanged.isEmpty)
    }

    @Test func theMarkToolSaysIt() async {
        let session = await open().session
        session.choose(.mark)
        session.tap(id, at: .zero)
        #expect(session.markNotice == "The blue hold: \(HoldEditorText.markTakenBack)")
        session.tap(id, at: .zero)
        #expect(session.markNotice == nil && !session.model.hasChanges)
    }

    @Test func anOlderInstanceMarksItAgainAndGetsTodaysRequest() async throws {
        let json = """
        { "id": "\(id.uuidString)", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": null, "color": "blue",
          "hasProposedColor": false, "category": "Hand", "material": null, "handType": null, "isOnKickboard": false,
          "needsReview": true, "isVirtual": false, "revision": 3 }
        """
        let model = await Panel.open([try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8))]).model
        #expect(!model.takesDirections && !model.isShownMarked(id))
        model.toggleMarked(id)
        model.change(id) { $0.color = "red" }
        let name = WallPaths.id(id)
        let body = try Panel.body(model.batch)
        #expect(body == "{\"added\":[],\"deleted\":[],\"markedChanged\":[\"\(name)\"],\"updated\":"
            + "[{\"color\":\"red\",\"colorStillProposed\":false,\"expectedRevision\":3,\"id\":\"\(name)\",\"keepAbsent\":true}]}")
    }

    @Test func itGoesWithAMove_AndTheAnswerSaysWhatCameBack() async throws {
        let panel = await open { _, _ in
            .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [], restoredBoulders: 2))
        }
        let model = panel.model
        model.toggleMarked(id)
        model.change(id) { $0.x = 0.6 }
        #expect(model.batch.count == 2)
        let age = model.usesAge
        await model.save()
        #expect(model.notice == "Hold changes saved. 2 boulders are back." && model.usesAge > age)
        #expect(!model.hasChanges && !model.isShownMarked(id) && model.holds.first?.needsReview == false)
        let sent = try #require(panel.batches.sent.withLock { $0.first })
        #expect(sent.markedUnchanged == [id] && sent.updated.first?.geometry?.x == 0.6)
    }

    @Test func theWordsOfASave() {
        let edge = RetiredBoulder(id: UUID(), name: "Edge")
        #expect(HoldEditorText.saved(retired: [edge], restored: 1)
            == "Hold changes saved. 1 boulder is back. 1 boulder lost a hold and is historic now: Edge.")
        #expect(HoldEditorText.isSaved(HoldEditorText.saved(retired: [], restored: 1)))
    }

    @Test func anOlderAnswerSaysNothingOfIt() throws {
        let saved = try DocumentDecoder.decode(PanelHoldSaved.self, from: Data(#"{"savedIds":{},"retired":[],"holds":[]}"#.utf8))
        let stopped = """
        {"message":"No","saved":{"savedIds":{},"updated":[],"markedChanged":[],"deleted":[],"alreadyGone":[],"retired":[]}}
        """
        let progress = try DocumentDecoder.decode(PanelHoldStopped.self, from: Data(stopped.utf8)).saved
        #expect(saved.restored == 0 && progress.markedUnchanged == nil && progress.restoredBoulders == nil)
    }

    /// The panel cannot be read after the stop: what the answer names is all that is known.
    @Test func aStoppedSaveHasDoneThoseItNames() async {
        let taken = id
        let panel = await open(readsOnce: true) { count, _ in
            count == 1
                ? .stopped(PanelHoldStopped(message: "Stopped", saved: PanelHoldProgress(markedUnchanged: [taken])))
                : Self.saved
        }
        let model = panel.model
        model.toggleMarked(id)
        model.change(other) { $0.color = "red" }
        await model.save()
        #expect(model.unmarked.isEmpty && !model.isShownMarked(id))
        #expect(model.batch.markedUnchanged.isEmpty && model.batch.updated.map(\.id) == [other])
    }

    @Test func withoutAnAnswerItIsSentAgain() async {
        let panel = await open { count, _ in
            if count == 1 {
                throw URLError(.networkConnectionLost)
            }
            return Self.saved
        }
        let model = panel.model
        model.toggleMarked(id)
        await model.save()
        #expect(model.batch.markedUnchanged == [id])
        await model.save()
        let sent = panel.batches.sent.withLock { $0 }
        #expect(sent.count == 2 && sent.first == sent.last && !model.hasChanges)
    }

    /// Our own update and unmark count two revisions: that alone is nobody else.
    @Test func itsRevisionIsOurOwn() {
        let read = EditedHold(Panel.hold(needsReview: true))
        var sent = read
        sent.name = "Jug"
        var unanswered = UnansweredHold()
        unanswered.add(sent, isMarked: false, isUnmarked: true)
        var now = read
        now.needsReview = false
        now.revision = 5
        #expect(!unanswered.isPutBack(sent, read: read, now: now))
        now.revision = 6
        #expect(unanswered.isPutBack(sent, read: read, now: now))
    }
}
