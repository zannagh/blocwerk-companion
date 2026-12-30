import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// The pull directions a model suggests, in the "Pull" tool: what is kept, removed and sent. The photo shows at 400 by 800
/// points.
@MainActor
struct HoldPullSuggestionTests {
    private typealias Panel = HoldDirectionPanel
    private nonisolated static let sure = ProposedPull(dx: 0, dy: 0.04, certainty: 9)
    private nonisolated static let guess = ProposedPull(dx: 0.04, dy: 0, certainty: 4)
    private nonisolated static let unknown = ProposedPull(dx: 0.04, dy: 0, certainty: 1)

    private func open(
        _ suggested: ProposedPull? = sure, ends: Bool = true,
        save: (@Sendable (Int, PanelHoldBatch) throws -> PanelHoldOutcome)? = nil
    ) async -> Panel {
        let panel = await Panel.open(
            [Panel.hold(proposedPull: suggested), Panel.hold(Panel.second, x: 0.8, proposedPull: Self.guess)], save: save)
        panel.model.endsSuggestions = ends
        panel.session.choose(.pull)
        panel.model.selectedId = Panel.first
        return panel
    }

    private func first(_ panel: Panel) throws -> EditedHold {
        try #require(panel.model.holds.first { $0.id == Panel.first })
    }

    @Test func itIsReadOnlyBesideNoPull() throws {
        let json = """
        { "id": "7a000000-0000-4000-8000-000000000001", "x": 0.4, "y": 0.5, "radius": 0.03, "shapePoints": null,
          "color": null, "hasProposedColor": false, "category": "Hand", "material": null, "handType": null,
          "isOnKickboard": false, "needsReview": false, "isVirtual": false,
          "proposedPull": { "dx": 0, "dy": 0.04, "certainty": 9 } }
        """
        #expect(try DocumentDecoder.decode(PanelHold.self, from: Data(json.utf8)).proposedPull == Self.sure)
        let set = EditedHold(Panel.hold(pull: DocumentPoint(dx: 0, dy: 0.1), proposedPull: Self.sure))
        #expect(set.proposedPull == nil)
    }

    @Test(arguments: [true, false])
    func aKeptOneIsSentAsWhatItIs(ends: Bool) async throws {
        let panel = await open(ends: ends)
        #expect(!panel.model.hasChanges)
        panel.session.keepSuggestedPull()
        let update = try #require(panel.model.batch.updated.first)
        #expect(update.pull??.dx == 0 && (update.pull??.dy ?? 0) > 0 && update.expectedRevision == 3)
        #expect(update.pullWasSuggested && !update.dropProposedPull)
        #expect(try Panel.body(panel.model.batch).contains("\"pullWasSuggested\":true"))
        panel.session.undo()
        #expect(try first(panel).proposedPull == Self.sure && !panel.model.hasChanges)
    }

    @Test func aDrawnOneIsTheReadersOwn() async throws {
        let panel = await open()
        panel.session.setPull(dx: 1, dy: 0)
        let update = try #require(panel.model.batch.updated.first)
        #expect(update.pull??.dy == 0 && !update.pullWasSuggested && !update.dropProposedPull)
        #expect(try first(panel).proposedPull == nil)
    }

    @Test func aDragThatEndsWhereItBeganLeavesIt() async throws {
        let panel = await open(), session = panel.session
        #expect(session.beginDrag(at: CGPoint(x: 0.5, y: 0.5), onPicked: false))
        session.drag(to: CGPoint(x: 0.5, y: 0.7))
        #expect(try first(panel).proposedPull == nil)
        session.drag(to: CGPoint(x: 0.5, y: 0.5))
        session.endDrag()
        #expect(try first(panel).proposedPull == Self.sure && !panel.model.hasChanges)
    }

    /// An older instance cannot end one: nothing is sent, and the row has no button for it.
    @Test(arguments: [true, false])
    func aRemovedOneIsEndedWithoutAPull(ends: Bool) async throws {
        let panel = await open(Self.unknown, ends: ends)
        panel.session.keepSuggestedPull()
        #expect(!panel.model.hasChanges)
        panel.session.removeSuggestedPull()
        let update = panel.model.batch.updated.first
        #expect(update?.dropProposedPull == (ends ? true : nil) && update?.pull == nil)
        if ends {
            #expect(!(try Panel.body(panel.model.batch)).contains("\"pull\""))
        }
    }

    @Test func allSureOnesAreKeptInOneStep() async throws {
        let panel = await open()
        panel.model.selectedId = nil
        #expect(HoldEditorText.suggestions(panel.session.suggestedPulls)?.hasPrefix("2 directions are suggested") == true)
        panel.session.keepSurePulls()
        #expect(panel.model.batch.updated.map(\.id) == [Panel.first])
        panel.session.undo()
        #expect(!panel.model.hasChanges && !panel.model.history.canUndo)
    }

    /// `now` is the hold after somebody else was at it: they set a direction, ended the suggestion, or changed something else.
    @Test(arguments: [
        (Panel.hold(pull: DocumentPoint(dx: 0.1, dy: 0), revision: 4), DocumentPoint(dx: 0.1, dy: 0), true),
        (Panel.hold(revision: 5), nil, true),
        (Panel.hold(name: "Jug", revision: 4, proposedPull: sure), DocumentPoint(dx: 0, dy: 0.06), false),
    ] as [(PanelHold, DocumentPoint?, Bool)])
    func aKeptOneNeverOverrulesSomebodyElse(now: PanelHold, pull: DocumentPoint?, clashes: Bool) {
        let read = EditedHold(Panel.hold(proposedPull: Self.sure))
        var mine = read
        mine.keepSuggestion()
        let (hold, clashed) = mine.replayed(from: read, onto: EditedHold(now))
        #expect(hold.pull?.dx == pull?.dx && abs((hold.pull?.dy ?? 0) - (pull?.dy ?? 0)) < 1e-9)
        #expect(clashed == clashes && hold.proposedPull == nil)
    }

    /// The suggestion was ended without a new revision: the instance answers with what it kept.
    @Test func theAnswerSaysWhatTheInstanceKept() async throws {
        let panel = await open { _, _ in
            .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [Panel.hold()]))
        }
        panel.session.keepSuggestedPull()
        await panel.model.save()
        #expect(try first(panel).pull == nil && first(panel).proposedPull == nil && !panel.model.hasChanges)
        #expect(panel.model.failure == HoldEditorText.suggestionGone(1))
    }

    @Test func aWrittenOneIsSaidToBeSaved() async throws {
        let panel = await open { _, batch in
            .saved(PanelHoldSaved(savedIds: [:], retired: [], holds: [Panel.hold(pull: batch.updated[0].pull ?? nil, revision: 4)]))
        }
        panel.session.keepSuggestedPull()
        await panel.model.save()
        #expect(try first(panel).pull != nil && panel.model.failure == nil && !panel.model.hasChanges)
    }

    /// The mark forgets the suggestion, but one that somebody removed before must not come back with it.
    @Test func aKeptOneOnAMarkedHoldIsStillSentAsWhatItIs() async throws {
        let panel = await open()
        panel.session.keepSuggestedPull()
        panel.model.toggleMarked(Panel.first)
        let update = try #require(panel.model.batch.updated.first)
        #expect(update.pullWasSuggested && update.pull != nil && panel.model.batch.markedChanged == [Panel.first])
    }

    /// A hold marked as changed is another one: the suggestion was for the old one.
    @Test func aMarkForgetsIt() async throws {
        var hold = EditedHold(Panel.hold(proposedPull: Self.sure))
        let read = hold
        hold.forgetOldHold(read)
        #expect(hold.proposedPull == nil && read.withoutForgotten.proposedPull == nil)
        hold.recallOldHold(read)
        #expect(hold == read)
    }

    @Test func theChosenOnesArrowShowsWhereOthersHaveNoRoom() throws {
        let size = CGSize(width: 400, height: 800)
        // The second hold lies right below the first, in the way of its arrow.
        var holds = [EditedHold(Panel.hold(proposedPull: Self.sure)), EditedHold(Panel.hold(Panel.second))]
        holds[1].y = 0.56
        let shown: Set = [Panel.first]
        #expect(HoldPullSuggestionLayout(holds, shown: shown, chosen: nil, size: size).places.isEmpty)
        let place = try #require(HoldPullSuggestionLayout(holds, shown: shown, chosen: Panel.first, size: size).places.first)
        #expect(place.isChosen && !place.isGuess && place.arrow.tip.y > place.arrow.start.y)
        // A large one it sits on is not.
        holds[1].radius = 0.2
        #expect(HoldPullSuggestionLayout(holds, shown: shown, chosen: nil, size: size).places.count == 1)
    }
}
