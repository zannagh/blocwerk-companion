import Foundation

/// A directory entry is enough to open the wall. There is no account, invitation or share token.
struct PublicWall: Decodable, Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String

    private enum CodingKeys: CodingKey {
        case id, wallId, name
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .wallId) ?? values.decode(UUID.self, forKey: .id)
        name = try values.decode(String.self, forKey: .name)
    }
}

struct PublicWallsAPI: Sendable {
    static let origin = URL(string: "https://blocwerk.app")!
    static let path = "/api/v1/public-walls"
    private static let session = VisitAPI.plainSession(requestTimeout: DemoAPI.requestTimeout)

    static func offersSection(on instance: URL?) -> Bool {
        guard let instance, let parts = URLComponents(url: instance, resolvingAgainstBaseURL: false) else {
            return false
        }
        return parts.scheme?.lowercased() == "https" && parts.host?.lowercased() == "blocwerk.app"
            && (parts.port == nil || parts.port == 443)
            && parts.user == nil && parts.password == nil
            && (parts.path.isEmpty || parts.path == "/") && parts.query == nil && parts.fragment == nil
    }

    private let client: APIClient

    init?(instance: URL?, session: URLSession? = nil) {
        guard Self.offersSection(on: instance) else {
            return nil
        }
        client = APIClient(
            baseURL: Self.origin, authorizer: PublicWallAuthorizer(origin: Self.origin, scope: .directory),
            session: session ?? Self.session, followsSameOriginRedirects: false)
    }

    func walls() async throws -> [PublicWall] {
        let data = try await client.send(Self.path, method: "GET")
        return try DocumentDecoder.decode([PublicWall].self, from: data)
    }
}

/// Also protects the HTTP client handed to services beside the wall.
struct PublicWallAuthorizer: RequestAuthorizing {
    enum Scope: Sendable {
        case directory
        case wall(UUID)

        func permits(_ path: String) -> Bool {
            switch self {
            case .directory:
                return path == PublicWallsAPI.path
            case .wall(let id):
                let prefix = "/api/walls/\(WallPaths.id(id))/"
                return path.hasPrefix(prefix) && path.count > prefix.count
                    && !path.split(separator: "/").contains("..")
            }
        }
    }

    let origin: URL
    let scope: Scope

    func authorize(_ request: URLRequest) async throws -> URLRequest {
        guard request.httpMethod == "GET", request.httpBody == nil, request.httpBodyStream == nil else {
            throw APIError.status(405)
        }
        guard let url = request.url, SameOriginRedirects.allows(from: origin, to: url),
              url.user == nil, url.password == nil, scope.permits(url.path(percentEncoded: false)),
              url.query == nil
        else {
            throw APIError.status(403)
        }
        var request = request
        request.httpShouldHandleCookies = false
        request.setValue(nil, forHTTPHeaderField: "Authorization")
        request.setValue(nil, forHTTPHeaderField: "Cookie")
        return request
    }
}
