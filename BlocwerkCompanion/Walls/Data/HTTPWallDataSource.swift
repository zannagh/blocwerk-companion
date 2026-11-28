import Foundation

/// Reads the documents from a Blocwerk instance. Documents are named by their sha, so a copy on disk never needs
/// revalidating; only the wall list, the index and the marks always go to the network. Routes and shapes follow the
/// server's `docs/companion-api.md`: a device key in `Authorization: Bearer`, from the authorizer.
struct HTTPWallDataSource: DocumentWallDataSource {
    let baseURL: URL
    var authorizer: any RequestAuthorizing = AnonymousAuthorizer()
    var session: URLSession = .shared
    var store = ShaFileStore.documents

    /// The device key's wall list (`/api/v1/me/walls`), in the web's order, with member counts.
    func wallSummaries() async throws -> [WallSummary] {
        guard let data = try await fetch(WallPaths.meWalls) else {
            throw WallDataError.notFound(WallPaths.meWalls)
        }
        return try DocumentDecoder.decode([MeWall].self, from: data).map(WallSummary.init(meWall:))
    }

    func fetch(_ path: String) async throws -> Data? {
        let key = Self.storeKey(for: path)
        if let key, let stored = store.data(for: key) {
            return stored
        }
        var request = URLRequest(url: baseURL.appending(path: path))
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await session.data(for: authorizer.authorize(request))
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200:
            if let key {
                store.save(data, for: key)
            }
            return data
        case 404:
            return nil
        case 401:
            throw WallDataError.unauthorized
        case 403:
            // A wall the reader cannot see answers 403 on the document and feed routes.
            throw WallDataError.notFound(path)
        default:
            throw WallDataError.http(status)
        }
    }

    /// The disk key of an immutable document (`/d/{kind}/{sha}`); nil for anything that changes.
    static func storeKey(for path: String) -> String? {
        let parts = path.split(separator: "/").map(String.init)
        guard parts.count == 6, parts[3] == "d", WallPaths.isSha(parts[5]) else {
            return nil
        }
        return "\(parts[4])-\(parts[5]).json"
    }
}
