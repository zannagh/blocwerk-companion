import Foundation
import Testing
@testable import Blocwerk

/// The revise's "Hold to see original": when there is something to see, and which old photo is shown.
@MainActor
struct ReviseOriginalTests {
    private func model(_ mode: BoulderEditorMode) async throws -> BoulderEditorModel {
        let wall = try await FixtureWallDataSource().wall(WallFixtureIDs.wide)
        let model = BoulderEditorModel(wallId: WallFixtureIDs.wide, mode: mode)
        model.prepare(with: wall)
        return model
    }

    @Test func aReviseReadsTheBoulderAsItWasSet() async throws {
        let reads = FakeGenerationReads(then: GenerationFixtures.then(), panels: GenerationFixtures.panels)
        let model = try await model(.revise(WallFixtureIDs.pinky))
        await model.loadReference(from: reads)
        #expect(model.reference?.generation == 2 && reads.panelReads == [2])
        // Read once: a second load of the page asks nothing.
        await model.loadReference(from: reads)
        #expect(reads.thenReads == 1)
    }

    @Test func nothingOlderMeansNoButton() async throws {
        let none = FakeGenerationReads(then: GenerationFixtures.then(generation: nil), panels: GenerationFixtures.panels)
        let model = try await model(.revise(WallFixtureIDs.pinky))
        await model.loadReference(from: none)
        #expect(model.reference == nil && none.panelReads.isEmpty)
        // An instance without the routes, or no connection.
        await model.loadReference(from: FakeGenerationReads())
        #expect(model.reference == nil)
        await model.loadReference(from: nil)
        #expect(model.reference == nil)
    }

    @Test func aNewBoulderHasNoOriginal_AndIsNotReadFor() async throws {
        let reads = FakeGenerationReads(then: GenerationFixtures.then(), panels: GenerationFixtures.panels)
        let model = try await model(.create(variantOf: nil))
        await model.loadReference(from: reads)
        #expect(model.reference == nil && reads.thenReads == 0)
    }

    @Test func theOldPhotoOfThePickersCellIsShown_ElseTheOneWithMostHolds() throws {
        let original = try #require(BoulderOriginal(then: GenerationFixtures.then(), panels: GenerationFixtures.panels))
        let right = WallPanel(id: UUID(), col: 1, row: 0, sha: nil, isOutdated: false)
        #expect(original.panel(beside: right)?.id == GenerationFixtures.right)
        // A cell the boulder had no hold on, a cell the old wall did not have, and no panel at all.
        let far = WallPanel(id: UUID(), col: 5, row: 0, sha: nil, isOutdated: false)
        #expect(original.panel(beside: far)?.id == GenerationFixtures.centre)
        #expect(original.panel(beside: nil)?.id == GenerationFixtures.centre)
        let onCentreOnly = BoulderThen(
            generation: 2, holds: [GenerationFixtures.hold(GenerationFixtures.onCentre, panel: GenerationFixtures.centre)],
            boulderHolds: [], missingHolds: 0)
        let centred = try #require(BoulderOriginal(then: onCentreOnly, panels: GenerationFixtures.panels))
        #expect(centred.panel(beside: right)?.id == GenerationFixtures.centre)
    }
}
