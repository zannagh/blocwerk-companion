import CryptoKit
import Foundation

/// Reads one wall through its share token, with no account: the instance's demo wall now, other people's share links
/// later. The token goes on the wall's document, asset and feed routes (`ShareTokenAuthorizer`); no device key is ever
/// sent and nothing else is asked, so no reader marks, wall list or member routes. The reader is an outsider and may
/// not write (`isReadOnly`). Its files are kept under a cache identity of their own (`WallCaches.demoPartition`), so
/// they never mix with a signed-in account's cache, and the wall opens offline once it was read.
struct ShareTokenWallDataSource: DocumentWallDataSource {
    let instance: URL
    let wallId: UUID
    /// The wall's name as the instance gave it, for the card before its documents are read.
    let name: String
    /// The document, asset and feed reads, keyed to this source's own folders.
    let http: HTTPWallDataSource
    /// The demo's photo files (`WallCaches.images(partition:)`, or under the tests' root).
    let images: ShaFileStore
    /// The wall and a digest of the token: the services beside it are made again when either changes.
    let serviceIdentity: String

    init(instance: URL, wallId: UUID, name: String, token: String, session: URLSession? = nil, root: URL? = nil) {
        self.instance = instance
        self.wallId = wallId
        self.name = name
        let client = APIClient(
            baseURL: instance, authorizer: ShareTokenAuthorizer(wallId: wallId, token: token, instance: instance),
            session: session ?? Self.session)
        let partition = WallCaches.demoPartition(for: instance)
        let folders = WallCaches.demoFolders(for: instance, root: root)
        http = HTTPWallDataSource(client: client, store: folders.documents, scanStore: folders.scanFiles)
        images = folders.images
        let digest = SHA256.hash(data: Data(token.utf8)).prefix(8).map { String(format: "%02x", $0) }.joined()
        serviceIdentity = "\(partition)|\(WallPaths.id(wallId))|\(digest)"
    }

    init(instance: URL, demo: DemoWall, session: URLSession? = nil, root: URL? = nil) {
        self.init(
            instance: instance, wallId: demo.wallId, name: demo.name, token: demo.readToken, session: session, root: root)
    }

    /// No shared or stored cookies: the token is the only thing that names the reader. One for the app's lifetime.
    static let session = VisitAPI.plainSession()

    var cacheIdentity: String {
        WallCaches.demoPartition(for: instance)
    }

    var cacheFolders: WallCacheFolders? {
        folders
    }

    var isReadOnly: Bool {
        true
    }

    var instanceSource: HTTPWallDataSource? {
        http
    }

    /// The one wall, as a card read from its documents.
    func wallSummaries() async throws -> [WallSummary] {
        let data = try await wall(wallId)
        return [WallSummary(wall: data.wall, boulders: data.boulders)]
    }

    func wallList() async throws -> WallList {
        let marker = SavedReadMarker()
        let walls = try await SavedReadMarker.$current.withValue(marker) { try await wallSummaries() }
        return WallList(walls: walls, savedAt: marker.savedAt)
    }

    func wall(_ id: UUID) async throws -> WallData {
        guard id == wallId else {
            throw WallDataError.notFound(WallPaths.index(id))
        }
        let marker = SavedReadMarker()
        var data = try await SavedReadMarker.$current.withValue(marker) { try await readWall(id) }
        data.savedAt = marker.savedAt
        return data
    }

    /// The wall's own routes go to the instance (or the saved copy); anything else, such as the reader's marks, has
    /// no answer for a share link and is not asked.
    func fetch(_ path: String) async throws -> Data? {
        guard reads(path) else {
            return nil
        }
        return try await http.fetch(path)
    }

    func savedCopy(_ path: String) -> Data? {
        reads(path) ? http.savedCopy(path) : nil
    }

    func revalidate(_ path: String) async throws -> Data? {
        reads(path) ? try await http.revalidate(path) : nil
    }

    /// The shared picture is public catalogue data, asked without the token; the wall's own goes with it.
    func holdProductImage(_ id: UUID) async throws -> Data? {
        try await http.holdProductImage(id)
    }

    func holdProductImage(_ id: UUID, wallId: UUID, version: String) async throws -> Data? {
        wallId == self.wallId ? try await http.holdProductImage(id, wallId: wallId, version: version) : nil
    }

    func savedWallCount() -> Int {
        http.store.count(prefix: "index-")
    }

    /// Forgets the demo's documents, photos and scan files; a signed-in account's cache is not touched.
    func clearSaved() {
        WallCaches.clearDemo(folders)
    }

    private var folders: WallCacheFolders {
        WallCacheFolders(documents: http.store, scanFiles: http.scanStore, images: images)
    }

    private func reads(_ path: String) -> Bool {
        ShareTokenAuthorizer.isWallRoute(path, wallId: wallId)
    }
}
