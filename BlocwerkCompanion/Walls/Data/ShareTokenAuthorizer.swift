import Foundation

/// Reads one wall with its share token, as a share link does: the token goes as `?token=` on that wall's own routes
/// (`/api/walls/{w}/…`: the documents, assets, manifest and feed) and nowhere else. No key and no cookie is ever sent,
/// and only reads leave: any other method is refused here, before it reaches the instance.
struct ShareTokenAuthorizer: RequestAuthorizing {
    let wallId: UUID
    let token: String

    func authorize(_ request: URLRequest) async throws -> URLRequest {
        guard ["GET", "HEAD"].contains(request.httpMethod ?? "GET") else {
            throw APIError.status(405)
        }
        var request = request
        request.setValue(nil, forHTTPHeaderField: "Authorization")
        request.setValue(nil, forHTTPHeaderField: "Cookie")
        request.httpShouldHandleCookies = false
        guard let url = request.url, Self.isWallRoute(url.path(), wallId: wallId),
              var parts = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else {
            return request
        }
        var items = (parts.queryItems ?? []).filter { $0.name != "token" }
        items.append(URLQueryItem(name: "token", value: token))
        parts.queryItems = items
        request.url = parts.url ?? url
        return request
    }

    /// Whether `path` is one of the wall's share-token routes (also on an instance served under a path prefix).
    static func isWallRoute(_ path: String, wallId: UUID) -> Bool {
        let parts = path.split(separator: "/").map(String.init)
        let id = WallPaths.id(wallId)
        return parts.indices.contains { at in
            at + 3 < parts.count && parts[at] == "api" && parts[at + 1] == "walls" && parts[at + 2] == id
        }
    }
}
