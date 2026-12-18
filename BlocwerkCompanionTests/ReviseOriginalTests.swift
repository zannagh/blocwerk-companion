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

    private func older() -> FakeGenerationReads {
        FakeGenerationReads(then: GenerationFixtures.then(), panels: GenerationFixtures.panels)
    }

    @Test func aReviseReadsTheBoulderAsItWasSet_OncePerSource() async throws {
        let reads = older()
        let model = try await model(.revise(WallFixtureIDs.pinky))
        await model.loadReference(from: reads, identity: "a")
        #expect(model.reference?.generation == 2 && reads.panelReads == [2])
        await model.loadReference(from: reads, identity: "a")
        #expect(reads.thenReads == 1)
    }

    @Test func anotherSourceDropsWhatWasRead_AndReadsAgain() async throws {
        let reads = older()
        let model = try await model(.revise(WallFixtureIDs.pinky))
        await model.loadReference(from: reads, identity: "a")
        #expect(model.reference != nil)
        // The other instance has no older state: the button goes, it does not show the first one's photo.
        let none = FakeGenerationReads(then: GenerationFixtures.then(generation: nil))
        await model.loadReference(from: none, identity: "b")
        #expect(model.reference == nil && none.thenReads == 1)
        await model.loadReference(from: reads, identity: "a")
        #expect(model.reference != nil && reads.thenReads == 2)
    }

    @Test func nothingOlder_OrNothingThatLandsOnAPhoto_MeansNoButton() async throws {
        let none = FakeGenerationReads(then: GenerationFixtures.then(generation: nil), panels: GenerationFixtures.panels)
        let model = try await model(.revise(WallFixtureIDs.pinky))
        await model.loadReference(from: none, identity: "a")
        #expect(model.reference == nil && none.panelReads.isEmpty)
        await model.loadReference(from: FakeGenerationReads(then: GenerationFixtures.then(), panels: []), identity: "a")
        #expect(model.reference == nil)
        await model.loadReference(from: nil, identity: "a")
        #expect(model.reference == nil)
    }

    @Test func anInstanceWithoutTheRoutes_AndNoConnection_MeanNoButton_AndALaterReadStillFindsIt() async throws {
        let model = try await model(.revise(WallFixtureIDs.pinky))
        // 404: the fake without answers.
        await model.loadReference(from: FakeGenerationReads(), identity: "a")
        #expect(model.reference == nil)
        let reads = older()
        reads.thenError = URLError(.notConnectedToInternet)
        await model.loadReference(from: reads, identity: "a")
        #expect(model.reference == nil)
        reads.thenError = nil
        await model.loadReference(from: reads, identity: "a")
        #expect(model.reference != nil)
    }

    @Test func aCancelledReadSetsNothing() async throws {
        let model = try await model(.revise(WallFixtureIDs.pinky))
        let inFlight = older()
        inFlight.duringPanels = { withUnsafeCurrentTask { $0?.cancel() } }
        await Task { await model.loadReference(from: inFlight, identity: "a") }.value
        #expect(model.reference == nil && inFlight.panelReads == [2])
        let request = older()
        request.panelsError = URLError(.cancelled)
        await model.loadReference(from: request, identity: "a")
        #expect(model.reference == nil)
    }

    @Test func theOneReadTellsItsOutcomesApart() async {
        let wall = WallFixtureIDs.wide, boulder = WallFixtureIDs.pinky
        func read(_ service: FakeGenerationReads) async -> BoulderOriginalAnswer {
            await BoulderOriginalRead.read(wallId: wall, boulderId: boulder, service: service)
        }
        if case .original(let found) = await read(older()) {
            #expect(found.generation == 2)
        } else {
            Issue.record("An older state was not read")
        }
        #expect(await read(FakeGenerationReads(then: GenerationFixtures.then(generation: nil))) == .nothingOlder)
        #expect(await read(FakeGenerationReads(then: GenerationFixtures.then(), panels: [])) == .unshowable)
        #expect(await read(FakeGenerationReads()) == .failed)
        let offline = older()
        offline.thenError = URLError(.timedOut)
        #expect(await read(offline) == .failed)
        let cancelled = older()
        cancelled.thenError = URLError(.cancelled)
        #expect(await read(cancelled) == .cancelled)
        cancelled.thenError = CancellationError()
        #expect(await read(cancelled) == .cancelled)
    }

    @Test func aNewBoulder_AndAReadOnlyReader_AreNotReadFor() async throws {
        let reads = older()
        let new = try await model(.create(variantOf: nil))
        await new.loadReference(from: reads, identity: "a")
        #expect(new.reference == nil && reads.thenReads == 0)
        let readOnly = FixtureWallDataSource(readOnlyWall: WallFixtureIDs.wide)
        let revise = try await model(.revise(WallFixtureIDs.pinky))
        await revise.loadReference(from: GenerationReads.service(forReader: readOnly), identity: readOnly.cacheIdentity)
        #expect(revise.reference == nil)
    }

    @Test func whileTheOriginalIsUpThePickerTakesNoInput_AndEveryWayOutLowersIt() {
        var press = ReviseOriginalPress()
        #expect(!press.isShown && press.pickerTakesInput(hasPhoto: true) && press.accessibilityValue == "Hidden")
        press.pressChanged(true)
        #expect(press.isShown && press.covers(hasPhoto: true) && !press.pickerTakesInput(hasPhoto: true))
        #expect(press.accessibilityValue == "Showing the original")
        // The finger came off, or the system took the touch (a scroll, an alert): the gesture reports not pressed.
        press.pressChanged(false)
        #expect(!press.isShown && press.pickerTakesInput(hasPhoto: true))
        // VoiceOver switches it, and the page or the app going away lowers it.
        press.toggle()
        #expect(press.isShown && !press.pickerTakesInput(hasPhoto: true))
        press.reset()
        #expect(!press.isShown && press.pickerTakesInput(hasPhoto: true))
        press.toggle()
        press.toggle()
        #expect(!press.isShown)
    }

    @Test func withoutAPhotoToShowThereIsNoButton_AndThePickerIsNeverDisabled() async throws {
        var press = ReviseOriginalPress()
        press.pressChanged(true)
        #expect(!press.covers(hasPhoto: false) && press.pickerTakesInput(hasPhoto: false))
        // The button follows the photo: none before the read, one after it.
        let model = try await model(.revise(WallFixtureIDs.pinky))
        #expect(model.referencePanel == nil)
        await model.loadReference(from: older(), identity: "a")
        #expect(model.referencePanel != nil)
    }

    @Test func aChangedSourceDropsTheOldReferenceAtOnce_BeforeItsOwnReads() async throws {
        let model = try await model(.revise(WallFixtureIDs.pinky))
        await model.loadReference(from: older(), identity: "a")
        #expect(model.referencePanel != nil)
        model.forgetReference(unlessFrom: "a")
        #expect(model.reference != nil)
        // The page's first step for the new source, before anything is read from it.
        model.forgetReference(unlessFrom: "b")
        #expect(model.reference == nil && model.referencePanel == nil)
    }

    @Test func theOldPhotoOfThePickersCellIsShown_ElseTheOneWithMostHolds() throws {
        let original = try #require(BoulderOriginal(then: GenerationFixtures.then(), panels: GenerationFixtures.panels))
        let right = WallPanel(id: UUID(), col: 1, row: 0, sha: nil, isOutdated: false)
        #expect(original.panel(beside: right)?.id == GenerationFixtures.right)
        // A cell the old wall did not have, and no panel at all.
        let far = WallPanel(id: UUID(), col: 5, row: 0, sha: nil, isOutdated: false)
        #expect(original.panel(beside: far)?.id == GenerationFixtures.centre)
        #expect(original.panel(beside: nil)?.id == GenerationFixtures.centre)
        // A cell the old wall had, but without a hold of the boulder.
        let onCentreOnly = BoulderThen(
            generation: 2, holds: [GenerationFixtures.hold(GenerationFixtures.onCentre, panel: GenerationFixtures.centre)],
            boulderHolds: [], missingHolds: 0)
        let centred = try #require(BoulderOriginal(then: onCentreOnly, panels: GenerationFixtures.panels))
        #expect(centred.panel(beside: right)?.id == GenerationFixtures.centre)
    }

    @Test func photosWithAsManyHoldsAreTakenByRowThenColumn() throws {
        let ids = (0..<3).map { _ in UUID() }
        // One hold each on (col 0, row 1), (col 2, row 0) and (col 1, row 0), given out of order.
        let cells = [(0, 1), (2, 0), (1, 0)]
        let panels = zip(ids, cells).map { id, cell in
            WallDocumentPanel(id: id, col: cell.0, row: cell.1, generation: 2, sha: nil, type: "image/jpeg")
        }
        let then = BoulderThen(
            generation: 2, holds: ids.map { GenerationFixtures.hold(UUID(), panel: $0) }, boulderHolds: [], missingHolds: 0)
        let original = try #require(BoulderOriginal(then: then, panels: panels))
        #expect(original.start?.id == ids[2])
        #expect(original.panel(beside: nil)?.id == ids[2])
        let withoutFirstRow = BoulderThen(
            generation: 2, holds: [GenerationFixtures.hold(UUID(), panel: ids[0])], boulderHolds: [], missingHolds: 0)
        #expect(try #require(BoulderOriginal(then: withoutFirstRow, panels: panels)).start?.id == ids[0])
    }

    @Test func theCaptionSaysHowManyHoldsTheOldPhotosCannotShow() {
        #expect(ReviseOriginalPeek.caption(missing: 0) == "Original")
        #expect(ReviseOriginalPeek.caption(missing: 1) == "Original · 1 hold not shown")
        #expect(ReviseOriginalPeek.caption(missing: 3) == "Original · 3 holds not shown")
    }
}
