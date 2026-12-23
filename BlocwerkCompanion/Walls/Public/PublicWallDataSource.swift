import Foundation

/// Uses the demo's document reader and asset paths. No feed, mark polling, account cache or demo token.
struct PublicWallDataSource: DocumentWallDataSource {
    let wallId: UUID
    let cacheIdentity: String
    let http: HTTPWallDataSource
    let isReadOnly = true
    private let scope: PublicWallAuthorizer.Scope
    private let root: URL?
    private let videos = PublicVideoAllowList()

    var instanceSource: HTTPWallDataSource? { http }

    var cacheFolders: WallCacheFolders? {
        WallCacheFolders(
            documents: http.store, scanFiles: http.scanStore, images: WallCaches.images(partition: cacheIdentity, root: root))
    }

    init(wallId: UUID, origin: URL = PublicWallsAPI.origin, session: URLSession? = nil, root: URL? = nil) {
        self.wallId = wallId
        scope = .wall(wallId)
        self.root = root
        let partition = "public-\(WallCaches.partition(for: origin))-\(WallPaths.id(wallId))"
        cacheIdentity = partition
        let client = APIClient(
            baseURL: origin, authorizer: PublicWallAuthorizer(origin: origin, scope: scope, videos: videos),
            session: session ?? Self.session, followsSameOriginRedirects: false)
        http = HTTPWallDataSource(
            client: client, store: WallCaches.store("wall-documents/\(partition)", root: root),
            scanStore: WallCaches.store("scan-files/\(partition)", root: root))
    }

    private static let session = VisitAPI.plainSession()

    func wallSummaries() async throws -> [WallSummary] {
        let data = try await wall(wallId)
        return [WallSummary(wall: data.wall, boulders: data.boulders)]
    }

    /// The shared reader asks for marks alongside the documents. Stop those before even checking the cache.
    func fetch(_ path: String) async throws -> Data? {
        guard scope.permits(path, videos: videos) else {
            return nil
        }
        // A wall can become private again. Never reopen it from a saved index or keep visitor comments on disk.
        if path == WallPaths.index(wallId) || path.contains("/d/") {
            guard let data = try await http.answer(path)?.data else {
                // The wall is private again, or gone: nothing of it stays on this iPhone.
                if path == WallPaths.index(wallId) {
                    clearCache()
                }
                return nil
            }
            if let expected = HTTPWallDataSource.contentSha(of: path), HTTPWallDataSource.sha256(data) != expected {
                throw WallDataError.integrity(path)
            }
            return data
        }
        return try await http.fetch(path)
    }

    /// The reader of this wall's comments, clips and pictures for one opening of a boulder: a new one each time, so its
    /// visit is new too.
    func makeVisitor(now: @escaping @Sendable () -> Date = { Date() }) -> PublicVisitorAPI {
        PublicVisitorAPI(client: http.client, wallId: wallId, videos: videos, now: now)
    }

    /// Forgets everything kept of this wall: documents, photos and scan files, on disk and in memory. A public wall is
    /// never kept for offline use, so this runs when the visitor closes it and when the server no longer lists it.
    func clearCache() {
        http.store.removeAll()
        WallCaches.images(partition: cacheIdentity, root: root).removeAll()
        ScanFileGenerations.removeAll(http.scanStore)
        WallImageCache.shared.removeAll()
    }

    func savedCopy(_ path: String) -> Data? {
        scope.permits(path, videos: videos) ? http.savedCopy(path) : nil
    }

    func revalidate(_ path: String) async throws -> Data? {
        scope.permits(path, videos: videos) ? try await http.revalidate(path) : nil
    }
}
