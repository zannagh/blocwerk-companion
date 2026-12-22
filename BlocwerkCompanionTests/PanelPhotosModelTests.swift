import Foundation
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct PanelPhotosModelTests {
    private typealias Support = PanelPhotoSupport
    private let two = Support.wall([(0, 0, "a"), (1, 0, "b")])

    private func model(_ source: PanelWallSource, reader: PanelPhotoOwner = Support.reader) async -> PanelPhotosModel {
        let model = PanelPhotosModel(wallId: Support.wallId)
        model.matcher = FixedPanelMatcher()
        model.readyDelay = .zero
        await model.load(source, reader: reader)
        return model
    }

    private func clean(_ source: PanelWallSource) {
        PanelPhotoSupport.discardAll(partition: source.cacheIdentity)
    }

    @Test func nothingIsStoredBeforeTheReaderConfirms() async {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        await model.add(Support.jpeg())
        await model.askNext(source)
        #expect(model.selected == .centre && model.guess?.reason == .order && model.draft.answers.isEmpty)
        model.confirm()
        #expect(model.draft.answers.map(\.cell) == [.centre] && model.draft.waiting.isEmpty && model.asked == nil)
        #expect(model.draft.answers[0].basedOnSha == Support.sha("a"))
    }

    @Test func theReaderCanPickAnotherPanelThanTheGuess() async {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.choose(Support.right)
        model.confirm()
        #expect(model.draft.answers.map(\.cell) == [Support.right])
    }

    @Test func aClearMatchIsPreselected() async {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        model.matcher = FixedPanelMatcher(found: [.centre: 0.9, Support.right: 0.2])
        await model.add(Support.jpeg())
        await model.askNext(source)
        #expect(model.guess == PanelGuess(cell: Support.right, reason: .looks) && model.selected == Support.right)
    }

    @Test func theDraftSurvivesARestart() async throws {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let first = await model(source)
        await first.add(Support.jpeg())
        await first.add(Support.jpeg(.green))
        await first.askNext(source)
        first.confirm()
        let second = await model(source)
        #expect(second.draft == first.draft && second.draft.photoCount == 2)
        let store = try #require(second.store)
        #expect(FileManager.default.fileExists(atPath: store.url(second.draft.answers[0].file).path(percentEncoded: false)))
    }

    @Test func retakingDeletesAPhotoAndReplacingPutsItBack() async throws {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        let store = try #require(model.store)
        await model.add(Support.jpeg())
        await model.askNext(source)
        let dropped = try #require(model.asked)
        model.dropAsked()
        #expect(model.draft.isEmpty && !FileManager.default.fileExists(atPath: store.url(dropped).path(percentEncoded: false)))
        for color in [UIColor.red, .green] {
            await model.add(Support.jpeg(color))
            await model.askNext(source)
            model.choose(.centre)
            model.confirm()
        }
        let replaced = try #require(model.draft.waiting.first)
        #expect(model.draft.answers.count == 1 && model.draft.waiting.count == 1)
        await model.askNext(source)
        #expect(model.asked == replaced)
        model.dropAsked()
        let files = try FileManager.default.contentsOfDirectory(atPath: store.folder.path(percentEncoded: false)).filter { $0.hasSuffix("jpg") }
        #expect(model.draft.waiting.isEmpty && files == [model.draft.answers[0].file])
    }

    @Test func changingAPanelAsksAgainAndLeavesTheOtherOpen() async {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        model.changePanel(.centre)
        await model.askNext(source)
        #expect(model.guess == PanelGuess(cell: .centre, reason: .earlier))
        model.choose(Support.right)
        model.confirm()
        #expect(model.draft.answers.map(\.cell) == [Support.right])
    }

    @Test func keepingIsDroppedWhenThePanelGetsAPhoto() async {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        model.setKept(.centre, true)
        await model.add(Support.jpeg())
        await model.askNext(source)
        #expect(model.selected == Support.right)
        model.choose(.centre)
        model.confirm()
        #expect(model.draft.kept.isEmpty)
    }

    @Test func offlineKeepsEverythingAndSendsNothing() async {
        let source = PanelWallSource(document: two, savedAt: .now)
        defer { clean(source) }
        let model = await model(source)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        let stub = StubPanelUpdateService(cells: [.centre, Support.right])
        await model.send(source, reader: Support.reader) { _, store, _ in PanelUpdateSender(service: stub, store: store) }
        #expect(model.failure == PanelUpdateError.offline.errorDescription && model.draft.answers.count == 1)
        #expect(await stub.uploads.isEmpty)
    }

    @Test func signOutCountsAndDeletesThePhotos() async {
        let source = PanelWallSource(document: two)
        let model = await model(source)
        await model.add(Support.jpeg())
        #expect(PanelPhotoStore.photoCount(partition: source.cacheIdentity, of: Support.reader) == 1)
        PanelPhotosModels.signOut(Support.reader, of: source.cacheIdentity)
        #expect(PanelPhotoStore.drafts(partition: source.cacheIdentity).isEmpty)
    }

    @Test func photosNobodyNamesAreSweptOnTheNextStart() async throws {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let first = await model(source)
        await first.add(Support.jpeg())
        let store = try #require(first.store)
        let stray = try store.add(Support.jpeg(.green))
        let second = await model(source)
        #expect(!FileManager.default.fileExists(atPath: store.url(stray).path(percentEncoded: false)))
        #expect(FileManager.default.fileExists(atPath: store.url(second.draft.waiting[0]).path(percentEncoded: false)))
    }

    @Test func sharedFilesAreNamedAfterTheirPanels() async throws {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        let files = try PanelPhotoSharing.files(
            for: model.draft, wallName: two.name, store: try #require(model.store))
        #expect(files.map(\.lastPathComponent) == ["Attic-1 - Centre panel.jpg"])
        PanelPhotoSharing.removeCopies()
    }
}
