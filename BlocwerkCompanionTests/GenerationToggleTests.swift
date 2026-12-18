import Foundation
import Testing
@testable import Blocwerk

/// When the boulder page offers "Now" and "Then", and what it reads for it.
@MainActor
struct GenerationToggleTests {
    private let wall = WallFixtureIDs.wide
    private let boulder = WallFixtureIDs.pinky

    @Test(arguments: [
        (true, true, false, false, true),
        (true, false, true, false, true),
        (true, false, false, true, true),
        (true, false, false, false, false),
        (false, true, true, true, false),
    ])
    func theSwitchIsOfferedAsOnTheWeb(hasThen: Bool, needsReview: Bool, isHistoric: Bool, showingThen: Bool, offered: Bool) {
        #expect(GenerationToggleRules.offers(
            hasThen: hasThen, needsReview: needsReview, isHistoric: isHistoric, showingThen: showingThen) == offered)
    }

    @Test func onlyABoulderThatNeedsALookIsReadFor() {
        #expect(GenerationToggleRules.wantsThen(needsReview: true, isHistoric: false))
        #expect(GenerationToggleRules.wantsThen(needsReview: false, isHistoric: true))
        #expect(!GenerationToggleRules.wantsThen(needsReview: false, isHistoric: false))
    }

    @Test func aBoulderThatNeedsNoLookIsNotReadFor_AndHasNoSwitch() async {
        let reads = FakeGenerationReads(then: GenerationFixtures.then(), panels: GenerationFixtures.panels)
        let model = BoulderGenerationModel()
        await model.load(wallId: wall, boulderId: boulder, wanted: false, drawnNow: 1, service: reads)
        #expect(model.original == nil && !model.showsThen && reads.thenReads == 0)
    }

    @Test func nothingOlderMeansNoSwitch_AndThePanelsAreNotAsked() async {
        let reads = FakeGenerationReads(then: GenerationFixtures.then(generation: nil), panels: GenerationFixtures.panels)
        let model = BoulderGenerationModel()
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(model.original == nil && !model.showsThen)
        #expect(reads.thenReads == 1 && reads.panelReads.isEmpty)
        #expect(!GenerationToggleRules.offers(hasThen: model.original != nil, needsReview: true, isHistoric: true, showingThen: false))
    }

    @Test func anOlderStateIsReadWithThePanelsOfItsGeneration_AndThePageStaysOnNow() async {
        let reads = FakeGenerationReads(then: GenerationFixtures.then(), panels: GenerationFixtures.panels)
        let model = BoulderGenerationModel()
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 2, service: reads)
        #expect(model.original?.generation == 2 && reads.panelReads == [2])
        #expect(!model.showsThen)
    }

    @Test func aBoulderTodaysWallDrawsNothingOfOpensOnThen_AndAReloadKeepsTheReadersChoice() async {
        let reads = FakeGenerationReads(then: GenerationFixtures.then(), panels: GenerationFixtures.panels)
        let model = BoulderGenerationModel()
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(model.showsThen)
        model.showsThen = false
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(!model.showsThen && model.original != nil)
    }

    @Test func aFailedReadShowsNoSwitch_ButKeepsWhatWasReadForTheSameBoulder() async {
        let reads = FakeGenerationReads()
        let model = BoulderGenerationModel()
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(model.original == nil && !model.showsThen)

        reads.thenAnswer = GenerationFixtures.then()
        reads.panelsAnswer = GenerationFixtures.panels
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(model.original != nil && model.showsThen)
        reads.panelsAnswer = nil
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(model.original != nil && model.showsThen)
        await model.load(wallId: wall, boulderId: UUID(), wanted: true, drawnNow: 0, service: reads)
        #expect(model.original == nil && !model.showsThen)
    }

    @Test func anOlderStateThatLandsOnNoPhotoLeavesThen() async {
        let reads = FakeGenerationReads(then: GenerationFixtures.then(), panels: GenerationFixtures.panels)
        let model = BoulderGenerationModel()
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(model.showsThen)
        reads.panelsAnswer = []
        await model.load(wallId: wall, boulderId: boulder, wanted: true, drawnNow: 0, service: reads)
        #expect(model.original == nil && !model.showsThen)
    }
}
