import Foundation
import Synchronization
import Testing
@testable import Blocwerk

/// The scan files and the scan view on disk: kept once checked, read from disk on the next visit, never kept when the
/// server says `no-store`, the scan view asked again with its ETag, and all of it gone on sign-out.
struct ScanFileCacheTests {
    private func source(
        headers: [String: String] = [:], scanStore: ShaFileStore? = nil, _ handler: @escaping StubURLProtocol.Handler
    ) -> (HTTPWallDataSource, URL) {
        let (session, base) = StubURLProtocol.session(headers: headers, handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        let documents = ShaFileStore(folder: Self.temporaryFolder())
        return (HTTPWallDataSource(client: client, store: documents, scanStore: scanStore ?? Self.scanStore()), base)
    }

    private static func temporaryFolder() -> URL {
        FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    }

    private static func scanStore() -> ShaFileStore {
        ShaFileStore(folder: temporaryFolder())
    }

    @Test func servesAScanFileFromDiskOnTheNextVisit() async throws {
        let tile = Data("tile bytes".utf8)
        let sha = HTTPWallDataSource.sha256(tile)
        let wallId = UUID()
        let calls = Mutex(0)
        let handler: StubURLProtocol.Handler = { _ in
            calls.withLock { $0 += 1 }
            return (200, tile)
        }
        let kept = Self.scanStore()
        let (first, _) = source(scanStore: kept, handler)
        #expect(await ScanViewAPI.file(wallId, sha: sha, source: first) == tile)
        #expect(kept.data(for: sha) == tile)
        let (later, _) = source(scanStore: kept, handler)
        #expect(await ScanViewAPI.file(wallId, sha: sha, source: later) == tile)
        #expect(calls.withLock { $0 } == 1)
    }

    @Test func rejectsAScanFileWhoseBytesDoNotHashToItsSha() async throws {
        let sha = String(repeating: "c", count: 64)
        let wallId = UUID()
        let (http, _) = source { _ in (200, Data("not the tile".utf8)) }
        let path = ScanViewAPI.filePath(wallId, sha: sha)
        await #expect(throws: WallDataError.integrity(path)) { try await http.fetch(path) }
        #expect(http.scanStore.data(for: sha) == nil)
        #expect(await ScanViewAPI.file(wallId, sha: sha, source: http) == nil)
    }

    @Test func keepsNothingTheServerMarksNoStore() async throws {
        let tile = Data("kiosk tile".utf8)
        let sha = HTTPWallDataSource.sha256(tile)
        let wallId = UUID()
        let calls = Mutex(0)
        let (http, _) = source(headers: ["Cache-Control": "no-store", "ETag": "\"v1\""]) { request in
            calls.withLock { $0 += 1 }
            return (200, request.url?.path() == ScanViewAPI.path(wallId) ? Data(#"{"v":1}"#.utf8) : tile)
        }
        #expect(await ScanViewAPI.file(wallId, sha: sha, source: http) == tile)
        #expect(await ScanViewAPI.file(wallId, sha: sha, source: http) == tile)
        #expect(calls.withLock { $0 } == 2)
        #expect(http.scanStore.data(for: sha) == nil)
        #expect(try await http.revalidate(ScanViewAPI.path(wallId)) == Data(#"{"v":1}"#.utf8))
        #expect(http.savedCopy(ScanViewAPI.path(wallId)) == nil)
    }

    @Test func replacesAChangedScanViewAndKeepsAnUnchangedOne() async throws {
        let wallId = UUID()
        let path = ScanViewAPI.path(wallId)
        let answer = Mutex((200, Data(#"{"scan":"a"}"#.utf8)))
        let (http, base) = source(headers: ["ETag": "\"t1\""]) { _ in answer.withLock { $0 } }
        #expect(try await http.revalidate(path) == Data(#"{"scan":"a"}"#.utf8))
        #expect(http.savedCopy(path) == Data(#"{"scan":"a"}"#.utf8))
        #expect(StubURLProtocol.recorded(for: base).last?.value(forHTTPHeaderField: "If-None-Match") == nil)

        answer.withLock { $0 = (200, Data(#"{"scan":"b"}"#.utf8)) }
        #expect(try await http.revalidate(path) == Data(#"{"scan":"b"}"#.utf8))
        #expect(StubURLProtocol.recorded(for: base).last?.value(forHTTPHeaderField: "If-None-Match") == "\"t1\"")
        #expect(http.savedCopy(path) == Data(#"{"scan":"b"}"#.utf8))

        answer.withLock { $0 = (304, Data()) }
        #expect(try await http.revalidate(path) == Data(#"{"scan":"b"}"#.utf8))

        answer.withLock { $0 = (404, Data()) }
        #expect(try await http.revalidate(path) == nil)
        #expect(http.savedCopy(path) == nil)
    }

    @MainActor
    @Test func signingOutClearsTheScanFiles() async throws {
        let instance = URL(string: "https://scan-clear.test")!
        let store = WallCaches.scanFiles(partition: WallCaches.partition(for: instance))
        store.save(Data("x".utf8), for: "k")
        WallCaches.clear(for: instance, signingOut: LeavingReader())
        #expect(store.data(for: "k") == nil)

        let client = APIClient(baseURL: instance)
        store.save(Data("y".utf8), for: "k")
        HTTPWallDataSource(client: client).clearSaved()
        #expect(store.data(for: "k") == nil)
    }
}
