import Foundation
import Testing
@testable import Blocwerk

/// The highlight "Suggested colours": its holds, the walk that goes on by itself, and that no hold is answered unseen.
@MainActor
struct HoldSuggestedTests {
    private static let ids = HoldSuggestedSupport.ids

    @Test func theHoldsWithAProposedColour() async throws {
        let session = await HoldSuggestedSupport.session([
            HoldSuggestedSupport.hold(0, color: "purple"), HoldSuggestedSupport.hold(1, proposed: false),
            HoldSuggestedSupport.hold(2, kind: .notFound),
        ])
        #expect(session.highlights.map(\.name) == ["Changes", "Usage", "Missing details", "Suggested colours"])
        let suggested = try #require(session.highlights.last)
        #expect(suggested.about == "Read from the photo, not confirmed yet")
        #expect(suggested.nothing == "None is waiting on this photo")
        #expect(suggested.count == 1)
        session.show(.suggested)
        #expect(session.walkLines == ("1 hold with a suggested colour", "Go through them one by one"))
        session.walk(1)
        #expect(session.walkLines == ("1 of 1", "Suggested: Purple"))
        session.layers.notFound = true
        #expect(session.highlights.last?.count == 2)
    }

    @Test func theColoursAreSpeltAsTheRestOfTheEditorSpellsThem() {
        #expect(HoldPalette.displayName(nil) == "No colour")
        #expect(HoldPalette.displayName("gray") == "Grey")
    }

    @Test func keepAnotherColourAndRemovingEachGoOnOnce() async {
        let session = await HoldSuggestedSupport.walking()
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(session.goOn(at: 10))
        #expect(!session.goOn(at: 10))
        #expect(session.model.selectedId == Self.ids[1])
        #expect(session.walkLines.first == "1 of 3")
        session.answerColour(Self.ids[1], nil, at: 20)
        #expect(session.goOn(at: 20))
        #expect(session.model.selectedId == Self.ids[2])
        session.pressCard(Self.ids[2], at: 30) { session.model.delete(Self.ids[2]) }
        #expect(session.goOn(at: 30))
        #expect(session.model.selectedId == Self.ids[3])
        #expect(session.walkLines.first == "1 of 1")
        // Each was one step of undo.
        session.undo()
        session.undo()
        session.undo()
        #expect(!session.model.history.canUndo)
    }

    @Test func nothingHappensToAHoldThatCannotHaveBeenSeen() async {
        let session = await HoldSuggestedSupport.walking()
        let next = Self.ids[1]
        session.answerColour(Self.ids[0], "blue", at: 100)
        #expect(session.goOn(at: 100))
        session.answerColour(next, "blue", at: 100.05)
        session.answerColour(next, "red", at: 100.39)
        session.pressCard(next, at: 100.39) { session.model.delete(next) }
        #expect(session.proposedHolds == Set(Self.ids[1...3]))
        #expect(session.model.holds.count == 5)
        // A choice for the hold before comes too late: it is not the picked one.
        session.answerColour(Self.ids[0], "red", at: 101)
        #expect(session.model.holds.first { $0.id == Self.ids[0] }?.color == "blue")
        session.answerColour(next, "blue", at: 100.41)
        #expect(session.proposedHolds == Set(Self.ids[2...3]))
    }

    @Test func aStepByTheArrowIsSeen() async {
        let session = await HoldSuggestedSupport.walking()
        session.answerColour(Self.ids[0], "blue", at: 100)
        #expect(session.goOn(at: 100))
        session.walk(1)
        session.walk(-1)
        session.answerColour(Self.ids[1], "blue", at: 100.1)
        #expect(session.proposedHolds == Set(Self.ids[2...3]))
    }

    @Test func theWayBackLeadsToTheAnsweredOnesAndForwardPassesThem() async {
        let session = await HoldSuggestedSupport.walking()
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(session.goOn(at: 10))
        session.walk(-1)
        #expect(session.model.selectedId == Self.ids[0])
        #expect(session.walkLines == ("Answered", "You can still change its colour"))
        session.answerColour(Self.ids[0], "red", at: 20)
        #expect(!session.goOn(at: 20))
        session.walk(1)
        #expect(session.model.selectedId == Self.ids[1])
        session.walk(-1)
        session.walk(-1)
        #expect(session.model.selectedId == Self.ids[3])
        session.walk(1)
        #expect(session.model.selectedId == Self.ids[1])
        // A tap on the answered one, which is not bright, leaves the walk where it is.
        session.tap(Self.ids[0], at: .zero)
        session.walk(1)
        #expect(session.model.selectedId == Self.ids[2])
    }

    @Test func undoAndDiscardOpenAHoldAgainAndPickNothing() async {
        let session = await HoldSuggestedSupport.walking()
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(session.goOn(at: 10))
        session.undo()
        #expect(!session.goOn(at: 20))
        #expect(session.model.selectedId == Self.ids[1])
        #expect(session.answeredHolds.isEmpty)
        #expect(session.walkLines.first == "2 of 4")
        session.answerColour(Self.ids[1], "blue", at: 30)
        #expect(session.goOn(at: 30))
        session.model.discard()
        #expect(!session.goOn(at: 40))
        #expect(session.answeredHolds.isEmpty)
        #expect(session.highlighted?.count == 4)
    }

    /// The hold before the walk's opens again and the walk's is removed: the one that followed it comes.
    @Test func theWalkKeepsItsPlaceWhenAnEarlierHoldOpensAgain() async {
        let session = await HoldSuggestedSupport.walking()
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(session.goOn(at: 10))
        session.undo()
        #expect(!session.goOn(at: 20))
        session.pressCard(Self.ids[1], at: 30) { session.model.delete(Self.ids[1]) }
        #expect(session.goOn(at: 30))
        #expect(session.model.selectedId == Self.ids[2])
    }

    @Test func withAnotherToolTheHoldIsAnsweredAndNothingMoves() async {
        let session = await HoldSuggestedSupport.walking()
        session.choose(.colour)
        session.paint = HoldPaint(color: "red")
        session.tap(Self.ids[0], at: .zero)
        #expect(!session.goOn(at: 10))
        #expect(session.tool == .colour)
        #expect(session.model.selectedId == nil)
        #expect(session.answeredHolds.map(\.id) == [Self.ids[0]])
        // Select again: it was counted then, so nothing moves now.
        session.choose(.select)
        #expect(!session.goOn(at: 20))
        session.walk(1)
        #expect(session.model.selectedId == Self.ids[1])
    }

    @Test func aHoldTakenAwayWithTheRemoveToolIsNotSaidToBeAnswered() async {
        let session = await HoldSuggestedSupport.walking()
        session.choose(.remove)
        session.tap(Self.ids[0], at: .zero)
        session.confirmRemoval()
        #expect(!session.model.holds.contains { $0.id == Self.ids[0] })
        #expect(!session.goOn(at: 10))
        #expect(session.walkLines == ("3 holds with a suggested colour", "Go through them one by one"))
    }

    @Test func afterTheLastOneNothingComesAndTheWayBackStays() async {
        let session = await HoldSuggestedSupport.session([HoldSuggestedSupport.hold(0)])
        session.show(.suggested)
        session.walk(1)
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(!session.goOn(at: 10))
        #expect(session.walkLines == ("0 holds with a suggested colour", "Nothing is left to look at"))
        #expect(!session.canStep(1))
        #expect(session.canStep(-1))
        session.walk(-1)
        #expect(session.walkLines.first == "Answered")
    }

    /// The last waiting hold was removed, so nothing is bright and the walk's hold is gone.
    @Test func afterTheLastOneWasRemovedTheWayBackLeadsToTheAnswered() async {
        let session = await HoldSuggestedSupport.session([HoldSuggestedSupport.hold(0), HoldSuggestedSupport.hold(1)])
        session.show(.suggested)
        session.walk(1)
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(session.goOn(at: 10))
        session.pressCard(Self.ids[1], at: 20) { session.model.delete(Self.ids[1]) }
        #expect(!session.goOn(at: 20))
        #expect(!session.canStep(1))
        #expect(session.canStep(-1))
        session.walk(-1)
        #expect(session.model.selectedId == Self.ids[0])
        #expect(session.walkLines == ("Answered", "You can still change its colour"))
    }

    @Test func anotherPhotoHighlightOrChipForgetsTheAnswered() async {
        let session = await HoldSuggestedSupport.walking()
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(session.goOn(at: 10))
        #expect(HoldEditorSession(model: session.model, tools: nil, after: session).highlight.answered.isEmpty)
        var chip = session.highlight
        chip.choose("sc", of: .suggested)
        #expect(chip.answered.isEmpty)
        session.show(.changes)
        #expect(session.highlight.answered.isEmpty)
    }

    @Test func theOtherHighlightsStayWhereTheyAre() async {
        let session = await HoldSuggestedSupport.session([
            HoldSuggestedSupport.hold(0, kind: .new), HoldSuggestedSupport.hold(1, kind: .new),
        ])
        session.show(.changes)
        session.walk(1)
        session.answerColour(Self.ids[0], "blue", at: 10)
        #expect(!session.goOn(at: 10))
        #expect(session.model.selectedId == Self.ids[0])
    }
}
