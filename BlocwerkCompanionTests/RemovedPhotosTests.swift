import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

/// Photos an admin removed for good, named by the wall's index: every copy goes, nothing else does.
struct RemovedPhotosTests {
    private static let gone = String(repeating: "a", count: 64)
    private static let stays = String(repeating: "b", count: 64)

    private let root = Fixtures.temporaryDirectory()
    private let wallId = WallFixtureIDs.wide

    private var folders: WallCacheFolders {
        WallCacheFolders(
            documents: WallCaches.store("wall-documents/me", root: root), scanFiles: WallCaches.store("scan-files/me", root: root),
            images: WallCaches.images(partition: "me", root: root))
    }

    private var memory: WallMemoryCaches {
        WallMemoryCaches(images: WallImageCache(), products: HoldProductImages())
    }

    @Test func everySizeGoes_InEveryReadersFolder_AndNothingElse() {
        let demo = WallCaches.images(partition: "demo@blocwerk.app", root: root)
        for store in [folders.images, demo] {
            for width in [320, 640, 1280, 2560] {
                store.save(Data("photo".utf8), for: "\(Self.gone)-\(width)")
            }
            store.save(Data("photo".utf8), for: "\(Self.stays)-640")
            store.save(Data("hold".utf8), for: "product-1-abc")
        }

        RemovedPhotos.forget([Self.gone], of: wallId, in: folders, http: [], memory: memory)

        for store in [folders.images, demo] {
            #expect(store.count(prefix: Self.gone) == 0)
            #expect(store.count(prefix: Self.stays) == 1)
            #expect(store.count(prefix: "product-") == 1)
        }
    }

    /// A zoom tile does not say which photo it was made for: all go once, and what is loaded afterwards stays.
    @Test func theScanFilesGoOnce_AndAgainForAnotherPhoto() {
        folders.scanFiles.save(Data("tile".utf8), for: Self.stays)
        RemovedPhotos.forget([Self.gone], of: wallId, in: folders, http: [], memory: memory)
        #expect(folders.scanFiles.count(prefix: "") == 0)

        folders.scanFiles.save(Data("tile".utf8), for: Self.stays)
        RemovedPhotos.forget([Self.gone], of: wallId, in: folders, http: [], memory: memory)
        #expect(folders.scanFiles.count(prefix: "") == 1)

        RemovedPhotos.forget([Self.gone, String(repeating: "c", count: 64)], of: wallId, in: folders, http: [], memory: memory)
        #expect(folders.scanFiles.count(prefix: "") == 0)
    }

    @Test func theSystemsStoreOfAnswersIsEmptied() async throws {
        let cache = URLCache(memoryCapacity: 1_000_000, diskCapacity: 0)
        let request = URLRequest(url: URL(string: "https://blocwerk.test\(WallPaths.asset(wallId, sha: Self.gone, width: 640))")!)
        let response = URLResponse(url: request.url!, mimeType: "image/jpeg", expectedContentLength: 5, textEncodingName: nil)
        cache.storeCachedResponse(CachedURLResponse(response: response, data: Data("photo".utf8)), for: request)
        try #require(cache.cachedResponse(for: request) != nil)

        RemovedPhotos.forget([Self.gone], of: wallId, in: folders, http: [cache], memory: memory)

        for _ in 0..<50 where cache.cachedResponse(for: request) != nil {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(cache.cachedResponse(for: request) == nil)
    }

    @Test func anIndexWithoutTheField_LeavesEverything() throws {
        let index = try DocumentDecoder.decode(DataDocumentIndex.self, from: Data(#"{"cursor":"1","docs":[]}"#.utf8))
        #expect(index.removedPhotos == nil)
        folders.images.save(Data("photo".utf8), for: "\(Self.stays)-640")
        folders.scanFiles.save(Data("tile".utf8), for: Self.stays)

        RemovedPhotos.forget(index.removedPhotos, of: wallId, in: folders, http: [], memory: memory)

        #expect(folders.images.count(prefix: "") == 1)
        #expect(folders.scanFiles.count(prefix: "") == 1)
        #expect(folders.documents.count(prefix: "") == 0)
    }

    /// Something that is no sha never becomes a file name.
    @Test func whatIsNoShaIsLeftOut() {
        folders.images.save(Data("photo".utf8), for: "\(Self.stays)-640")
        RemovedPhotos.forget(["", "..", String(Self.stays.prefix(8))], of: wallId, in: folders, http: [], memory: memory)
        #expect(folders.images.count(prefix: "") == 1)
    }

    /// Reading the wall is enough; the photo is in none of its documents any more.
    @Test func readingTheWall_TakesThePhotosItsIndexNames() async throws {
        var responses = try await WallFixtureResponses.documents(for: wallId)
        let path = WallPaths.index(wallId)
        let body = try #require(responses[path])
        var index = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
        index["removedPhotos"] = [Self.gone]
        responses[path] = try JSONSerialization.data(withJSONObject: index)
        let served = responses
        let (session, base) = StubURLProtocol.session { request in
            served[request.url?.path() ?? ""].map { (200, $0) } ?? (404, Data())
        }
        let demo = ShareTokenWallDataSource(instance: base, wallId: wallId, name: "Wide", token: "t", session: session, root: root)
        demo.images.save(Data("photo".utf8), for: "\(Self.gone)-1280")
        demo.images.save(Data("photo".utf8), for: "\(Self.stays)-1280")

        _ = try await demo.wall(wallId)

        #expect(demo.images.count(prefix: Self.gone) == 0)
        #expect(demo.images.count(prefix: Self.stays) == 1)
    }

    /// The photo was on its way while the index that names it was read.
    @Test func aDownloadThatEndsAfterwards_IsNotKept() async throws {
        let png = await MainActor.run {
            UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).pngData { $0.fill(CGRect(x: 0, y: 0, width: 2, height: 2)) }
        }
        let wallId = UUID()
        let places = Mutex<WallCacheFolders?>(nil)
        let (session, base) = StubURLProtocol.session { request in
            if request.url?.path().contains(Self.gone) == true, let folders = places.withLock({ $0 }) {
                RemovedPhotos.forget([Self.gone], of: wallId, in: folders, http: [])
            }
            return (200, png)
        }
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: folders.documents, scanStore: folders.scanFiles)
        let kept = try #require(source.cacheFolders)
        defer { kept.images.removeAll() }
        places.withLock { $0 = kept }
        let cache = WallImageCache()

        #expect(await cache.image(wallId: wallId, sha: Self.gone, widths: [640], source: source) == nil)
        #expect(await cache.image(wallId: wallId, sha: Self.stays, widths: [640], source: source) != nil)

        #expect(cache.cached(Self.gone, width: 640, partition: source.cacheIdentity) == nil)
        #expect(kept.images.count(prefix: Self.gone) == 0)
        #expect(kept.images.count(prefix: Self.stays) == 1)
    }

    /// The same picture, waiting on this iPhone to be sent by its owner, is no copy of the wall's.
    @Test func aPhotoNotSentYetStays() throws {
        let jpeg = Data("the same photo".utf8)
        let partition = "removed-\(UUID().uuidString)"
        let waiting = PanelPhotoStore(partition: partition, wallId: wallId)
        defer { waiting.discard() }
        let name = try waiting.add(jpeg)

        RemovedPhotos.forget([HTTPWallDataSource.sha256(jpeg)], of: wallId, in: folders, http: [], memory: memory)

        #expect(try Data(contentsOf: waiting.url(name)) == jpeg)
    }

    /// The list went away before every wall's index was read: the next load reads them, and only that one.
    @MainActor
    @Test func aReadAheadCutShort_IsDoneAgain() async throws {
        let ids = ["5c97d764-de30-4729-876a-057113711c6a", "6fd7fe28-6c22-4633-898a-1ffacbee0399"]
        let list = Data(("[" + ids.map { #"{"id":"\#($0)","name":"W","memberCount":1,"hasPhoto":false,"photoSha":null}"# }.joined(separator: ",") + "]").utf8)
        let running = Mutex<Task<Void, Never>?>(nil)
        let (session, base) = StubURLProtocol.session { request in
            if request.url?.path() == WallPaths.meWalls {
                return (200, list)
            }
            running.withLock { $0?.cancel() }
            return (403, Data())
        }
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: folders.documents, scanStore: folders.scanFiles)
        let model = WallListModel()
        let first = Task { await model.load(from: source) }
        running.withLock { $0 = first }
        await first.value
        running.withLock { $0 = nil }
        let indexes = { StubURLProtocol.recorded(for: base).compactMap { $0.url?.path() }.filter { $0.hasSuffix("/docs") } }
        #expect(indexes().count == 1)

        await model.load(from: source)
        #expect(Set(indexes()) == Set(ids.map { "/api/walls/\($0)/docs" }))
        let read = indexes().count
        await model.load(from: source)
        #expect(indexes().count == read)
    }
}
