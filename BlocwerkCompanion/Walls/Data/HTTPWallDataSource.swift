import CryptoKit
import Foundation

/// Reads the documents from the active Blocwerk instance through its `APIClient`, which signs with the device key and
/// signs out on a 401 (routes and shapes: the server's `docs/companion-api.md`). Documents are named by their sha;
/// one whose bytes hash to it is kept on disk, per instance, and never fetched again.
struct HTTPWallDataSource: DocumentWallDataSource {
    let client: APIClient
    let store: ShaFileStore

    init(client: APIClient, store: ShaFileStore? = nil) {
        self.client = client
        self.store = store ?? WallCaches.documents(for: client.baseURL)
    }

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    /// The device key's wall list (`/api/v1/me/walls`), in the web's order, with member counts.
    func wallSummaries() async throws -> [WallSummary] {
        guard let data = try await fetch(WallPaths.meWalls) else {
            throw WallDataError.notFound(WallPaths.meWalls)
        }
        return try DocumentDecoder.decode([MeWall].self, from: data).map(WallSummary.init(meWall:))
    }

    /// The member count from the wall list. No device route gives the role or the hold links yet, so the admin
    /// hint stays hidden.
    func facts(_ id: UUID) async -> WallFacts {
        guard let data = try? await fetch(WallPaths.meWalls),
              let walls = try? DocumentDecoder.decode([MeWall].self, from: data)
        else {
            return .unknown
        }
        return WallFacts(memberCount: walls.first { $0.id == id }?.memberCount)
    }

    func fetch(_ path: String) async throws -> Data? {
        let key = Self.storeKey(for: path)
        if let key, let stored = store.data(for: key) {
            return stored
        }
        let data: Data
        do {
            data = try await client.send(path, method: "GET")
        } catch let error as APIError {
            switch error {
            case .status(404): return nil
            // A wall the reader cannot see answers 403 on the document and feed routes.
            case .status(403): throw WallDataError.notFound(path)
            case .status(let status): throw WallDataError.http(status)
            case .unauthorized: throw WallDataError.unauthorized
            case .notHTTP: throw WallDataError.http(0)
            }
        }
        if let expected = Self.contentSha(of: path), Self.sha256(data) != expected {
            throw WallDataError.integrity(path)
        }
        if let key {
            store.save(data, for: key)
        }
        return data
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
