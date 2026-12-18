import Foundation
import Testing
@testable import Blocwerk

/// A boulder's older state as the page draws it.
struct BoulderOriginalTests {
    @Test func theHoldsAreDrawnOnThePanelsOfThatGenerationWithTheirRoles() throws {
        let original = try #require(BoulderOriginal(then: GenerationFixtures.then(missing: 2), panels: GenerationFixtures.panels))
        #expect(original.generation == 2 && original.missing == 2)
        #expect(original.grid.panels.map(\.id) == [GenerationFixtures.centre, GenerationFixtures.right])
        #expect(original.grid.panels.allSatisfy { !$0.isOutdated })
        #expect(original.panels == [GenerationFixtures.centre, GenerationFixtures.right])
        #expect(original.roles[GenerationFixtures.onCentre] == HoldRole(kind: .start, usage: .handAndFoot))
        #expect(original.roles[GenerationFixtures.onRight] == HoldRole(kind: .top, usage: .handOnly))
        // A hold the answer names no role for is a normal one.
        #expect(original.roles[GenerationFixtures.noPanel] == HoldRole(kind: .normal, usage: .handAndFoot))
    }

    @Test func aHoldOfNoPanelIsDrawnOnTheCentrePanel_AndThePageOpensOnThePhotoWithMostHolds() throws {
        let original = try #require(BoulderOriginal(then: GenerationFixtures.then(), panels: GenerationFixtures.panels))
        let centre = try #require(original.grid.centre)
        let drawn = original.grid.boulderHolds(on: centre, holdIds: Set(original.roles.keys)).map(\.id)
        #expect(Set(drawn) == [GenerationFixtures.onCentre, GenerationFixtures.noPanel])
        #expect(original.start?.id == GenerationFixtures.centre)
    }

    @Test func thereIsNothingToShowWithoutAGeneration_WithoutHolds_OrWithoutAPanelCarryingOne() {
        #expect(BoulderOriginal(then: GenerationFixtures.then(generation: nil), panels: GenerationFixtures.panels) == nil)
        let empty = BoulderThen(generation: 2, holds: [], boulderHolds: [], missingHolds: 3)
        #expect(BoulderOriginal(then: empty, panels: GenerationFixtures.panels) == nil)
        #expect(BoulderOriginal(then: GenerationFixtures.then(), panels: []) == nil)
        let elsewhere = BoulderThen(
            generation: 2, holds: [GenerationFixtures.hold(GenerationFixtures.onCentre, panel: UUID())], boulderHolds: [],
            missingHolds: 0)
        #expect(BoulderOriginal(then: elsewhere, panels: GenerationFixtures.panels) == nil)
    }

    @Test func aHoldWhosePanelIsNotOfThatGenerationIsNotDrawn_TheOthersAre() throws {
        let then = BoulderThen(
            generation: 2,
            holds: [
                GenerationFixtures.hold(GenerationFixtures.onCentre, panel: GenerationFixtures.centre),
                GenerationFixtures.hold(GenerationFixtures.onRight, panel: UUID()),
            ],
            boulderHolds: [], missingHolds: 0)
        let original = try #require(BoulderOriginal(then: then, panels: GenerationFixtures.panels))
        #expect(original.panels == [GenerationFixtures.centre])
        let drawn = original.grid.panels.flatMap { original.grid.boulderHolds(on: $0, holdIds: Set(original.roles.keys)) }
        #expect(drawn.map(\.id) == [GenerationFixtures.onCentre])
    }

    @Test func theNoteCountsTheHoldsThatCannotBeShown() {
        #expect(BoulderThenNotice.text(missing: 0, total: 8) == nil)
        #expect(BoulderThenNotice.text(missing: 1, total: 8)
            == "Only 7 of this boulder's 8 holds can be shown on the wall as it was then — the other 1 were set on holds "
            + "that aren't on these photos.")
        #expect(BoulderThenNotice.text(missing: 3, total: 8)
            == "Only 5 of this boulder's 8 holds can be shown on the wall as it was then — the other 3 were set on holds "
            + "that aren't on these photos.")
        #expect(BoulderThenNotice.text(missing: 9, total: 8) == nil)
    }
}
