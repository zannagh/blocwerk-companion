import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct PanelPhotoOwnerTests {
    private typealias Support = PanelPhotoSupport
    private let source = PanelWallSource(document: Support.wall([(0, 0, "a"), (1, 0, "b")]))

    private func model(_ reader: PanelPhotoOwner) async -> PanelPhotosModel {
        let model = PanelPhotosModel(wallId: Support.wallId)
        await model.load(source, reader: reader)
        return model
    }

    @Test func theKeyTellsReadersApartWithoutBeingStored() {
        let first = PanelPhotoOwner(accountId: nil, key: "bwk_one")
        #expect(first.keyTag.count == 16 && !first.keyTag.contains("one"))
        #expect(first.access(for: PanelPhotoOwner(accountId: nil, key: "bwk_one")) == .mine)
        #expect(first.access(for: PanelPhotoOwner(accountId: nil, key: "bwk_two")) == .unknown)
        #expect(first.access(for: PanelPhotoOwner(accountId: UUID(), key: "bwk_two")) == .someoneElses)
    }

    @Test func theSameAccountKeepsItsPhotosAfterANewSignIn() {
        let account = UUID()
        let before = PanelPhotoOwner(accountId: account, keyTag: "a")
        #expect(before.access(for: PanelPhotoOwner(accountId: account, keyTag: "b")) == .mine)
        // Offline the new key alone does not say who it is.
        #expect(before.access(for: PanelPhotoOwner(accountId: nil, keyTag: "b")) == .unknown)
    }

    /// After an account merge the same key answers with the other account.
    @Test func afterAnAccountMergeThePhotosAreStillTheirs() {
        let before = PanelPhotoOwner(accountId: UUID(), keyTag: "a")
        #expect(before.access(for: PanelPhotoOwner(accountId: UUID(), keyTag: "a")) == .mine)
        #expect(before.access(for: PanelPhotoOwner(accountId: UUID(), keyTag: "b")) == .someoneElses)
    }

    /// Merged, then a new key, and the photos' page was not opened in between.
    @Test func theNextSignInFindsThePhotosByTheMergedAccount() throws {
        let partition = "merge-\(UUID().uuidString)"
        defer { PanelPhotoSupport.discardAll(partition: partition) }
        let before = PanelPhotoOwner(accountId: UUID(), keyTag: "a")
        let merged = PanelPhotoOwner(accountId: UUID(), keyTag: "a")
        let other = PanelPhotoOwner(accountId: UUID(), keyTag: "other")
        let (mine, theirs) = (UUID(), UUID())
        for (wall, owner) in [(mine, before), (theirs, other)] {
            try PanelPhotoStore(partition: partition, wallId: wall).save(PanelPhotoDraft(wallId: wall, owner: owner, waiting: ["a.jpg"]))
        }
        PanelPhotoStore.signIn(merged, partition: partition)
        let later = PanelPhotoOwner(accountId: merged.accountId, keyTag: "new")
        #expect(PanelPhotoStore.drafts(partition: partition, of: later).compactMap { $0.load()?.wallId } == [mine])
        #expect(PanelPhotoStore(partition: partition, wallId: theirs).load()?.owner == other)
    }

    @Test func offlineNobodyElseSeesOrDeletesThePhotos() async {
        defer { PanelPhotoSupport.discardAll(partition: source.cacheIdentity) }
        let mine = PanelPhotoOwner(accountId: nil, keyTag: "a")
        await model(mine).add(Support.jpeg())
        let stranger = PanelPhotoOwner(accountId: nil, keyTag: "b")
        let other = await model(stranger)
        await other.add(Support.jpeg())
        other.deleteAll(reader: stranger)
        #expect(other.access == .unknown && other.draft.isEmpty)
        // Once the instance has named the other account, it may make room.
        let named = PanelPhotoOwner(accountId: UUID(), keyTag: "b")
        let known = await model(named)
        #expect(known.access == .someoneElses && known.draft.isEmpty)
        #expect(await model(mine).draft.photoCount == 1)
        known.deleteAll(reader: named)
        #expect(await model(mine).draft.isEmpty)
    }

    @Test func anotherReaderCannotSendThePhotos() async {
        defer { PanelPhotoSupport.discardAll(partition: source.cacheIdentity) }
        let model = await model(Support.reader)
        model.matcher = FixedPanelMatcher()
        model.readyDelay = .zero
        await model.add(Support.jpeg())
        await model.askNext(source)
        model.confirm()
        let stub = StubPanelUpdateService(cells: [.centre, Support.right])
        await model.send(source, reader: PanelPhotoOwner(accountId: UUID(), keyTag: "b")) { _, store, _ in
            PanelUpdateSender(service: stub, store: store)
        }
        #expect(model.failure == "These photos belong to another account.")
        #expect(await stub.uploads.isEmpty)
    }

    @Test func theQuestionBeforeDeletingNamesTheWall() async {
        defer { PanelPhotoSupport.discardAll(partition: source.cacheIdentity) }
        await model(PanelPhotoOwner(accountId: UUID(), keyTag: "a")).add(Support.jpeg())
        let other = await model(PanelPhotoOwner(accountId: UUID(), keyTag: "b"))
        // The wall is known although its photos are not shown.
        let name = other.wall?.name
        #expect(other.access == .someoneElses && name?.isEmpty == false)
        #expect(DeleteWaitingPhotosButton.title(wallName: name) == "Delete the waiting photos of “\(name ?? "")”?")
        #expect(DeleteWaitingPhotosButton.title(wallName: nil) == "Delete the waiting photos of this wall?")
    }
}
