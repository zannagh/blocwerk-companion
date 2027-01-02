import CryptoKit
import Foundation

/// Reads the documents from the active Blocwerk instance through its `APIClient`, which signs with the device key and
/// signs out on a 401 (routes and shapes: the server's `docs/companion-api.md`). Documents are named by their sha;
/// one whose bytes hash to it is kept on disk, per instance, and never fetched again.
struct HTTPWallDataSource: DocumentWallDataSource {
    let client: APIClient
    let store: ShaFileStore
    /// The scan files and the scan view (`HTTPWallDataSource+ScanFiles`).
    let scanStore: ShaFileStore
    let scanCapBytes: Int

    init(
        client: APIClient, store: ShaFileStore? = nil, scanStore: ShaFileStore? = nil,
        scanCapBytes: Int = WallCaches.scanFilesCapBytes
    ) {
        self.client = client
        self.store = store ?? WallCaches.documents(for: client.baseURL)
        self.scanStore = scanStore ?? WallCaches.scanFiles(partition: WallCaches.partition(for: client.baseURL))
        self.scanCapBytes = scanCapBytes
    }

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    var productModels: ProductModelLoader? {
        ProductModelLoader(client: client, store: ProductModelStore(partition: cacheIdentity))
    }

    var cacheFolders: WallCacheFolders? {
        WallCacheFolders(documents: store, scanFiles: scanStore, images: WallCaches.images(partition: cacheIdentity))
    }

    /// The device key's wall list (`/api/v1/me/walls`), in the web's order, with member counts.
    func wallSummaries() async throws -> [WallSummary] {
        guard let data = try await fetch(WallPaths.meWalls) else {
            throw WallDataError.notFound(WallPaths.meWalls)
        }
        return try DocumentDecoder.decode([MeWall].self, from: data).map(WallSummary.init(meWall:))
    }

    func wallList() async throws -> WallList {
        let marker = SavedReadMarker()
        let walls = try await SavedReadMarker.$current.withValue(marker) { try await wallSummaries() }
        return WallList(walls: walls, savedAt: marker.savedAt)
    }

    func wall(_ id: UUID) async throws -> WallData {
        let marker = SavedReadMarker()
        var data = try await SavedReadMarker.$current.withValue(marker) { try await readWall(id) }
        data.savedAt = marker.savedAt
        data.isIndexSaved = marker.isIndexSaved
        return data
    }

    /// Clears the saved documents, photos, scan files and cursor; the mark queue stays (the reader is still signed in).
    func clearSaved() {
        WallCaches.documents(for: client.baseURL).removeAll()
        WallCaches.images(partition: cacheIdentity).removeAll()
        ScanFileGenerations.removeAll(WallCaches.scanFiles(partition: cacheIdentity))
        WallImageCache.shared.removeAll()
        HoldProductImages.shared.removeAll()
        ProductModelStore(partition: cacheIdentity).removeAll()
        UserDefaults.standard.removeObject(forKey: "meChangesCursor-\(cacheIdentity)")
    }

    /// The walls whose index this iPhone kept, so they open offline.
    func savedWallCount() -> Int {
        store.count(prefix: "index-")
    }

    /// The member count from the wall list, the linked hold pairs and, for an admin or moderator, the cross-panel link
    /// state (`/api/v1/walls/{w}/hold-links`); the hint stays hidden for anyone else and where the route is missing.
    func facts(_ id: UUID) async -> WallFacts {
        guard let data = try? await fetch(WallPaths.meWalls),
              let walls = try? DocumentDecoder.decode([MeWall].self, from: data)
        else {
            return .unknown
        }
        let wall = walls.first { $0.id == id }
        var facts = WallFacts(
            memberCount: wall?.memberCount, isAdmin: wall?.role.map { $0 == "Admin" }, isOwner: wall?.isOwner, mayEditHolds: wall?.mayEditHolds)
        facts.isGuest = wall?.role == "Guest"
        // Every member reads the pairs; an older server answers a plain member 403, and then they stay unknown.
        if let links = try? await client.getDocument("/api/v1/walls/\(WallPaths.id(id))/hold-links", as: HoldLinksResponse.self) {
            facts.links = wall?.mayEditHolds == true ? links.status : nil
            facts.linkPairs = links.pairs
        }
        return facts
    }

    /// A document by its sha from disk, else from the instance (checked against its sha, then kept). The wall
    /// list, an index and the marks change, so they always go to the instance; the last answer is kept and used
    /// while the instance cannot be reached.
    func fetch(_ path: String) async throws -> Data? {
        if let sha = Self.scanFileSha(of: path) {
            return try await scanFile(path, sha: sha)
        }
        let key = Self.storeKey(for: path)
        if let key, let stored = store.data(for: key) {
            return stored
        }
        let savedKey = Self.savedKey(for: path)
        let answer: Data?
        do {
            answer = try await send(path)
        } catch let error as URLError where error.code != .cancelled {
            return try saved(savedKey, else: error)
        } catch WallDataError.http(UpdateRequiredSignal.status) {
            // Too old for the instance: what was saved stays readable.
            return try saved(savedKey, else: WallDataError.http(UpdateRequiredSignal.status))
        }
        guard let data = answer else {
            return nil
        }
        if let expected = Self.contentSha(of: path), Self.sha256(data) != expected {
            throw WallDataError.integrity(path)
        }
        if let key = key ?? savedKey {
            store.save(data, for: key)
        }
        return data
    }

    /// The last answer kept for a changing route, noted as such; `error` when there is none.
    private func saved(_ savedKey: String?, else error: any Error) throws -> Data {
        guard let savedKey, let saved = store.data(for: savedKey) else {
            throw error
        }
        SavedReadMarker.current?.note(store.savedAt(for: savedKey) ?? .distantPast, isIndex: savedKey.hasPrefix("index-"))
        return saved
    }

    /// A hold product's picture; nil on a 404 (none, or not approved yet). The caller keeps it by the product's
    /// `imageSha`, so it is fetched once per picture.
    func holdProductImage(_ id: UUID) async throws -> Data? {
        try await send(WallPaths.holdProductImage(id))
    }

    func holdProductImage(_ id: UUID, wallId: UUID, version: String) async throws -> Data? {
        try await send(WallPaths.holdProductImage(id, wallId: wallId, version: version))
    }

    /// Nil without an answer; a 404 is this product's alone: removed, merged, or on a wall the reader may not see.
    func showsOwnVersion(of productId: UUID, wallId: UUID) async -> Bool? {
        struct Version: Decodable {
            let changedForWall: Bool?
        }
        do {
            guard let data = try await send(WallPaths.wallHoldProduct(productId, wallId: wallId)) else {
                return false
            }
            return try DocumentDecoder.decode(Version.self, from: data).changedForWall == true
        } catch {
            return nil
        }
    }

    /// The body, or nil on a 404.
    private func send(_ path: String) async throws -> Data? {
        try await answer(path)?.data
    }

    /// The body with its response, or nil on a 404.
    func answer(
        _ path: String, headers: [String: String] = [:]
    ) async throws -> (data: Data, response: HTTPURLResponse)? {
        do {
            let (data, response) = try await client.checkedResponse(path, method: "GET", headers: headers)
            return (data, response)
        } catch let error as APIError {
            switch error {
            case .status(404): return nil
            // A wall the reader cannot see answers 403 on the document and feed routes.
            case .status(403): throw WallDataError.notFound(path)
            case .status(let status): throw WallDataError.http(status)
            case .unauthorized: throw WallDataError.unauthorized
            case .rateLimited: throw WallDataError.http(429)
            case .rejected: throw WallDataError.http(400)
            case .notHTTP: throw WallDataError.http(0)
            }
        }
    }

    /// Where the last answer of a changing route is kept: the wall list, an index, the marks, the disputes.
    static func savedKey(for path: String) -> String? {
        if path == WallPaths.meWalls {
            return "walls.json"
        }
        let parts = path.split(separator: "/").map(String.init)
        if parts.count == 4, parts[1] == "walls", parts[3] == "docs" {
            return "index-\(parts[2]).json"
        }
        if parts.count == 6, parts[1] == "v1", parts[5] == "mine" {
            return "mine-\(parts[4]).json"
        }
        if parts.count == 5, parts[1] == "v1", parts[4] == "grade-disputes" {
            return "disputes-\(parts[3]).json"
        }
        return nil
    }

    /// The disk key of an immutable document (`/d/{kind}/{sha}`); nil for anything that changes.
    static func storeKey(for path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        guard parts.count == 6, parts[3] == "d", WallPaths.isSha(parts[5]) else {
            return nil
        }
        return "\(parts[4])-\(parts[5]).json"
    }

    /// The sha a response must hash to: a document's, or an original asset's (`/a/{sha}` without a width; a
    /// rendition is a resized copy, so its bytes have no sha of their own to check).
    static func contentSha(of path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        if parts.count == 6, parts[3] == "d", WallPaths.isSha(parts[5]) {
            return parts[5]
        }
        if parts.count == 5, parts[3] == "a", WallPaths.isSha(parts[4]) {
            return parts[4]
        }
        return nil
    }

    static func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}
