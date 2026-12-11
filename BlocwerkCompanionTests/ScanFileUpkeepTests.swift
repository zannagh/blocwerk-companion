import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The scan file folder's upkeep: the size cap with least-recently-used eviction, a download that outlives a sign-out,
/// and the scan view asked for again (once) when a tile it names is gone.
struct ScanFileUpkeepTests {
    private static let tiles = ["tile-a-0", "tile-b-0", "tile-c-0"].map { Data($0.utf8) }

    private func source(
        scanStore: ShaFileStore, capBytes: Int = WallCaches.scanFilesCapBytes, _ handler: @escaping StubURLProtocol.Handler
    ) -> HTTPWallDataSource {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        let documents = ShaFileStore(folder: Self.temporaryFolder())
        return HTTPWallDataSource(client: client, store: documents, scanStore: scanStore, scanCapBytes: capBytes)
    }

    private static func temporaryFolder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }

    /// Serves each tile by its sha.
    private static func serveTiles(_ request: URLRequest) -> (Int, Data) {
        let sha = request.url?.lastPathComponent
        return tiles.first { HTTPWallDataSource.sha256($0) == sha }.map { (200, $0) } ?? (404, Data())
    }

    private static func setUsed(_ store: ShaFileStore, _ key: String, secondsAgo: TimeInterval) throws {
        let path = store.folder.appending(path: key).path()
        try FileManager.default.setAttributes([.modificationDate: Date(timeIntervalSinceNow: -secondsAgo)], ofItemAtPath: path)
    }

    @Test func dropsTheLeastRecentlyUsedFilesPastTheCap() async throws {
        let wallId = UUID()
        let store = ShaFileStore(folder: Self.temporaryFolder())
        let http = source(scanStore: store, capBytes: 20, Self.serveTiles)
        let (a, b, c) = (Self.tiles[0], Self.tiles[1], Self.tiles[2])
        let (shaA, shaB, shaC) = (HTTPWallDataSource.sha256(a), HTTPWallDataSource.sha256(b), HTTPWallDataSource.sha256(c))
        #expect(await ScanViewAPI.file(wallId, sha: shaA, source: http) == a)
        #expect(await ScanViewAPI.file(wallId, sha: shaB, source: http) == b)
        try Self.setUsed(store, shaA, secondsAgo: 100)
        try Self.setUsed(store, shaB, secondsAgo: 50)
        // Reading "a" from disk marks it as used, so "b" is now the least recently used.
        #expect(await ScanViewAPI.file(wallId, sha: shaA, source: http) == a)
        #expect(await ScanViewAPI.file(wallId, sha: shaC, source: http) == c)
        #expect(store.data(for: shaA) == a)
        #expect(store.data(for: shaB) == nil)
        #expect(store.data(for: shaC) == c)
    }

    @Test func neverDropsTheFileJustWritten() async throws {
        let store = ShaFileStore(folder: Self.temporaryFolder())
        let http = source(scanStore: store, capBytes: 1, Self.serveTiles)
        let sha = HTTPWallDataSource.sha256(Self.tiles[0])
        #expect(await ScanViewAPI.file(UUID(), sha: sha, source: http) == Self.tiles[0])
        #expect(store.data(for: sha) == Self.tiles[0])
    }

    @Test func savesUnderTheCapDoNotListTheFolder() async throws {
        let store = ShaFileStore(folder: Self.temporaryFolder())
        let http = source(scanStore: store, Self.serveTiles)
        for tile in Self.tiles {
            #expect(await ScanViewAPI.file(UUID(), sha: HTTPWallDataSource.sha256(tile), source: http) == tile)
        }
        // One listing counts the folder at the first save; the others only add to the count.
        #expect(ScanFileBudget.listingCount(of: store) == 1)
    }

    @Test func anUnchangedScanViewIsMarkedAsUsed() async throws {
        let store = ShaFileStore(folder: Self.temporaryFolder())
        let wallId = UUID()
        let path = ScanViewAPI.path(wallId)
        let status = Mutex(200)
        let (session, base) = StubURLProtocol.session(headers: ["ETag": "\"t1\""]) { _ in
            (status.withLock { $0 }, Data(#"{"scan":"a"}"#.utf8))
        }
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        let http = HTTPWallDataSource(client: client, store: ShaFileStore(folder: Self.temporaryFolder()), scanStore: store)
        _ = try await http.revalidate(path)
        let key = try #require(HTTPWallDataSource.revalidatedKey(for: path))
        try Self.setUsed(store, "\(key).json", secondsAgo: 1000)
        try Self.setUsed(store, "\(key).etag", secondsAgo: 1000)
        status.withLock { $0 = 304 }
        #expect(try await http.revalidate(path) == Data(#"{"scan":"a"}"#.utf8))
        for name in ["\(key).json", "\(key).etag"] {
            let used = try FileManager.default.attributesOfItem(atPath: store.folder.appending(path: name).path())[.modificationDate]
            #expect(try #require(used as? Date).timeIntervalSinceNow > -60)
        }
    }

    @Test func keepsNothingFromADownloadThatOutlivedASignOut() async throws {
        let store = ShaFileStore(folder: Self.temporaryFolder())
        let http = source(scanStore: store) { request in
            // The sign-out lands while the tile is on its way.
            ScanFileGenerations.removeAll(store)
            return Self.serveTiles(request)
        }
        let sha = HTTPWallDataSource.sha256(Self.tiles[0])
        #expect(await ScanViewAPI.file(UUID(), sha: sha, source: http) == Self.tiles[0])
        #expect(!FileManager.default.fileExists(atPath: store.folder.path()))
    }

    @Test func reportsAMissingTileButNotAFoundOne() async throws {
        let store = ShaFileStore(folder: Self.temporaryFolder())
        let http = source(scanStore: store, Self.serveTiles)
        let missing = Mutex(0)
        let gone = String(repeating: "d", count: 64)
        #expect(await ScanViewAPI.file(UUID(), sha: gone, source: http) { missing.withLock { $0 += 1 } } == nil)
        #expect(missing.withLock { $0 } == 1)
        let sha = HTTPWallDataSource.sha256(Self.tiles[0])
        #expect(await ScanViewAPI.file(UUID(), sha: sha, source: http) { missing.withLock { $0 += 1 } } != nil)
        #expect(missing.withLock { $0 } == 1)
    }

    @MainActor
    @Test func reloadsTheScanViewOncePerVisit() async {
        let reload = ScanViewReload()
        let loads = Mutex(0)
        for _ in 0..<3 {
            reload.tileMissing { loads.withLock { $0 += 1 } }
            await reload.idle()
        }
        #expect(loads.withLock { $0 } == 1)
        reload.reset()
        reload.tileMissing { loads.withLock { $0 += 1 } }
        await reload.idle()
        #expect(loads.withLock { $0 } == 2)
    }
}
