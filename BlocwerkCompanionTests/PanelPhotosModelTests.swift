import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct PanelPhotosModelTests {
    private typealias Support = PanelPhotoSupport
    private let two = Support.wall([(0, 0, "a"), (1, 0, "b")])

    private func model(_ source: PanelWallSource, reader: UUID? = nil) async -> PanelPhotosModel {
        let model = PanelPhotosModel(wallId: Support.wallId)
        model.matcher = FixedPanelMatcher()
        await model.load(source, reader: reader)
        return model
    }

    private func clean(_ source: PanelWallSource) {
        PanelPhotoStore.discardAll(partition: source.cacheIdentity)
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
        model.selected = Support.right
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

    @Test func retakingAndReplacingDeleteTheOldFiles() async throws {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        let store = try #require(model.store)
        await model.add(Support.jpeg())
        await model.askNext(source)
        let dropped = try #require(model.asked)
        model.dropAsked()
        #expect(model.draft.isEmpty && !FileManager.default.fileExists(atPath: store.url(dropped).path(percentEncoded: false)))
        for _ in 0..<2 {
            await model.add(Support.jpeg())
            await model.askNext(source)
            model.selected = .centre
            model.confirm()
        }
        let files = try FileManager.default.contentsOfDirectory(atPath: store.folder.path(percentEncoded: false)).filter { $0.hasSuffix("jpg") }
        #expect(model.draft.answers.count == 1 && files == [model.draft.answers[0].file])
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
        model.selected = Support.right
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
        model.selected = .centre
        model.confirm()
        #expect(model.draft.kept.isEmpty)
    }

    @Test func anotherAccountsPhotosAreNotShown() async {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let first = await model(source, reader: UUID())
        await first.add(Support.jpeg())
        let other = await model(source, reader: UUID())
        #expect(other.isSomebodyElses && other.draft.isEmpty)
        let offline = await model(source, reader: nil)
        #expect(!offline.isSomebodyElses && offline.draft.photoCount == 1)
    }

    @Test func offlineKeepsEverythingAndSendsNothing() async {
        let source = PanelWallSource(document: two, savedAt: .now)
        defer { clean(source) }
        let model = await model(source)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        let stub = StubPanelUpdateService(cells: [.centre, Support.right])
        await model.send(source) { _, store, _ in PanelUpdateSender(service: stub, store: store) }
        #expect(model.failure == PanelUpdateError.offline.errorDescription && model.draft.answers.count == 1)
        #expect(await stub.uploads.isEmpty)
    }

    @Test func aSentDraftIsForgotten() async throws {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let model = await model(source)
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        let stub = StubPanelUpdateService(cells: [.centre, Support.right])
        await model.send(source) { _, store, _ in PanelUpdateSender(service: stub, store: store) }
        #expect(model.isSent && model.failure == nil && model.draft.isEmpty)
        #expect(try #require(model.store).load() == nil)
        #expect(await stub.started?.keepModel == true)
    }

    @Test func signOutCountsAndDeletesThePhotos() async {
        let source = PanelWallSource(document: two)
        let model = await model(source)
        await model.add(Support.jpeg())
        #expect(PanelPhotoStore.photoCount(partition: source.cacheIdentity) == 1)
        PanelPhotoStore.discardAll(partition: source.cacheIdentity)
        #expect(PanelPhotoStore.photoCount(partition: source.cacheIdentity) == 0)
    }

    @Test func photosNobodyNamesAreSweptOnTheNextStart() async throws {
        let source = PanelWallSource(document: two)
        defer { clean(source) }
        let first = await model(source)
        await first.add(Support.jpeg())
        let store = try #require(first.store)
        let stray = try store.add(Support.jpeg())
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
