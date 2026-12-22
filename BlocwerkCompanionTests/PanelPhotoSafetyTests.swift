import Foundation
import Testing
import UIKit
@testable import Blocwerk

/// Damaged lists, large photos and errors that no longer apply.
@MainActor
struct PanelPhotoSafetyTests {
    private typealias Support = PanelPhotoSupport
    private let source = PanelWallSource(document: Support.wall([(0, 0, "a"), (1, 0, "b")]))

    private func model() async -> PanelPhotosModel {
        let model = PanelPhotosModel(wallId: Support.wallId)
        await model.load(source, reader: Support.reader)
        return model
    }

    @Test func aDamagedListKeepsItsPhotosUntilTheReaderDeletesThem() async throws {
        defer { PanelPhotoSupport.discardAll(partition: source.cacheIdentity) }
        let first = await model()
        await first.add(Support.jpeg())
        let store = try #require(first.store)
        try Data("broken".utf8).write(to: store.url("draft.json"))
        let second = await model()
        await second.add(Support.jpeg())
        #expect(second.access == .unreadable && store.isUnreadable && store.photoCount == 1)
        // Nobody can say whose they are: a sign-out neither counts nor deletes them.
        #expect(PanelPhotoStore.photoCount(partition: source.cacheIdentity, of: Support.reader) == 0)
        PanelPhotosModels.signOut(Support.reader, of: source.cacheIdentity)
        #expect(store.photoCount == 1)
        second.deleteAll(reader: Support.reader)
        #expect(second.access == .mine && store.photoCount == 0)
    }

    @Test func aPhotoIsAddedOnceAndKeepsItsNameWhenAddedAgain() async throws {
        defer { PanelPhotoSupport.discardAll(partition: source.cacheIdentity) }
        let model = await model()
        await model.add(Support.jpeg())
        let name = try #require(model.draft.waiting.first)
        await model.add(Support.jpeg())
        #expect(model.draft.waiting == [name] && model.failure == "You already added this photo.")
        model.readyDelay = .zero
        await model.askNext(source)
        model.dropAsked()
        await model.add(Support.jpeg())
        #expect(model.draft.waiting == [name])
        #expect(try #require(model.store).photoCount == 1)
    }

    @Test func theNextChangeClearsAnOldError() async {
        defer { PanelPhotoSupport.discardAll(partition: source.cacheIdentity) }
        let model = await model()
        await model.add(Data("no photo".utf8))
        #expect(model.failure != nil)
        model.setKept(.centre, true)
        #expect(model.failure == nil)
    }

    @Test func aLargePhotoIsShrunkAndASmallOneKeepsItsSize() async throws {
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let large = UIGraphicsImageRenderer(size: CGSize(width: 5_000, height: 100), format: format)
            .jpegData(withCompressionQuality: 0.8) { $0.fill(CGRect(x: 0, y: 0, width: 5_000, height: 100)) }
        let shrunk = try #require(UIImage(data: try await PanelPhotoImage.jpeg(large)))
        #expect(shrunk.size.width * shrunk.scale == 4_096)
        let small = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30), format: format)
            .jpegData(withCompressionQuality: 0.8) { $0.fill(CGRect(x: 0, y: 0, width: 40, height: 30)) }
        let kept = try #require(UIImage(data: try await PanelPhotoImage.jpeg(small)))
        #expect(kept.size.width * kept.scale == 40)
        await #expect(throws: UploadPrepareError.notAnImage) { try await PanelPhotoImage.jpeg(Data("x".utf8)) }
    }
}
