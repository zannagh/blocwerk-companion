import Foundation

/// Reads the documents from a Blocwerk instance. Documents are named by their sha, so a copy on disk never needs
/// revalidating; only the index, the summary and the marks always go to the network.
struct HTTPWallDataSource: DocumentWallDataSource {
    let baseURL: URL
    var authorizer: any RequestAuthorizing = AnonymousAuthorizer()
    var session: URLSession = .shared
    var store = ShaFileStore.documents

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
        case 401, 403:
            throw WallDataError.unauthorized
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
