import Foundation
import Testing
@testable import Blocwerk

/// Photos on this iPhone that no list names: nobody can be shown them, so they go by themselves.
@MainActor
struct PanelPhotoStrayTests {
    private typealias Support = PanelPhotoSupport
    private let source = PanelWallSource(document: Support.wall([(0, 0, "a"), (1, 0, "b")]))
    private var partition: String { source.cacheIdentity }

    /// A wall's folder with a photo and no list, as after the app ended between the two writes.
    private func stray(_ wallId: UUID = Support.wallId) throws -> PanelPhotoStore {
        let store = PanelPhotoStore(partition: partition, wallId: wallId)
        _ = try store.add(Support.jpeg(.blue))
        return store
    }

    private func model() async -> PanelPhotosModel {
        let model = PanelPhotosModels.model(partition: partition, wallId: Support.wallId)
        await model.load(source, reader: Support.reader)
        return model
    }

    /// Returns while the photo is still being converted: nothing of it is on disk.
    private func startAdding(to model: PanelPhotosModel) async -> Task<Void, Never> {
        let adding = Task { await model.add(Support.jpeg()) }
        while model.addsRunning == 0 {
            await Task.yield()
        }
        return adding
    }

    private func cleanUp() {
        PanelPhotosModels.signOut(nil, of: partition)
        Support.discardAll(partition: partition)
    }

    @Test func aSignOutTakesThemAndLeavesOthersLists() throws {
        defer { cleanUp() }
        let lost = try stray()
        let damaged = try stray(UUID())
        try Data("broken".utf8).write(to: damaged.url("draft.json"))
        let otherWall = UUID()
        let others = try stray(otherWall)
        try others.save(PanelPhotoDraft(wallId: otherWall, owner: PanelPhotoOwner(accountId: UUID(), keyTag: "b")))
        PanelPhotosModels.signOut(Support.reader, of: partition)
        #expect(lost.photoCount == 0)
        #expect(damaged.photoCount == 1 && others.photoCount == 1)
    }

    @Test func openingThePageTakesThem() async throws {
        defer { cleanUp() }
        let lost = try stray()
        let model = await model()
        #expect(lost.photoCount == 0 && model.access == .mine)
        await model.add(Support.jpeg())
        #expect(model.draft.photoCount == 1 && lost.photoCount == 1)
    }

    @Test func openingThePageLeavesAPhotoThatIsJustBeingAdded() async throws {
        defer { cleanUp() }
        let model = await model()
        let adding = await startAdding(to: model)
        let saving = try stray()
        #expect(model.addsRunning == 1)
        await model.load(source, reader: Support.reader)
        await adding.value
        #expect(saving.photoCount == 2, "the one being saved was deleted")
        #expect(model.draft.photoCount == 1)
    }

    @Test func aPhotoStillConvertedAtTheSignOutIsNotWritten() async {
        defer { cleanUp() }
        let model = await model()
        let adding = await startAdding(to: model)
        PanelPhotosModels.signOut(Support.reader, of: partition)
        await adding.value
        #expect(PanelPhotoStore(partition: partition, wallId: Support.wallId).photoCount == 0)
    }

    @Test func aPhotoWhoseListCannotBeSavedIsNotKept() async throws {
        defer { cleanUp() }
        let model = await model()
        let store = try #require(model.store)
        // A folder in the list's place: the photo can be written, the list cannot.
        try FileManager.default.createDirectory(at: store.url("draft.json"), withIntermediateDirectories: true)
        await model.add(Support.jpeg())
        #expect(store.photoCount == 0 && model.failure == "This could not be saved on this device.")
    }

    @Test func aListThatNamesNobodyCanBeDeletedAndStartedAgain() async throws {
        defer { cleanUp() }
        let unnamed = try stray()
        try unnamed.save(PanelPhotoDraft(wallId: Support.wallId, owner: nil))
        let model = await model()
        #expect(model.access == .unreadable && unnamed.photoCount == 1)
        model.deleteAll(reader: Support.reader)
        await model.add(Support.jpeg())
        #expect(model.access == .mine && unnamed.photoCount == 1 && model.draft.photoCount == 1)
    }
}
