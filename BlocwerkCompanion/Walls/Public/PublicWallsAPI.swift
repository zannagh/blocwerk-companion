import Foundation

/// A directory entry is enough to open the wall. There is no account, invitation or share token.
struct PublicWall: Decodable, Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String
    /// The cover photo's sha, when the wall has one.
    let photoSha: String?
}

/// One page of the server's list: `{ walls, nextPage }`.
struct PublicWallsPage: Decodable, Equatable, Sendable {
    let walls: [PublicWall]
    let nextPage: Int?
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

    /// `origin` is where the list is read; only tests name another one than blocwerk.app.
    init?(instance: URL?, origin: URL = PublicWallsAPI.origin, session: URLSession? = nil) {
        guard Self.offersSection(on: instance) else {
            return nil
        }
        client = APIClient(
            baseURL: origin, authorizer: PublicWallAuthorizer(origin: origin, scope: .directory),
            session: session ?? Self.session, followsSameOriginRedirects: false)
    }

    /// The most pages read: the server serves at most 20 of 50, and the list is not a way to walk an instance.
    static let maxPages = 10

    /// The walls in the server's order, or nil when the instance has no such list (the switch for public walls is off,
    /// so the route is not mapped and answers 404 like any unknown path).
    func walls() async throws -> [PublicWall]? {
        var all: [PublicWall] = []
        var page = 0
        for _ in 0..<Self.maxPages {
            guard let next = try await self.page(page) else {
                return all.isEmpty && page == 0 ? nil : all
            }
            all += next.walls
            guard let following = next.nextPage, following > page else {
                break
            }
            page = following
        }
        return all
    }

    /// One page of the list, the first being 0; nil when the instance has no list.
    func page(_ page: Int) async throws -> PublicWallsPage? {
        do {
            let path = page == 0 ? Self.path : "\(Self.path)?page=\(page)"
            let data = try await client.send(path, method: "GET")
            return try DocumentDecoder.decode(PublicWallsPage.self, from: data)
        } catch APIError.status(404) {
            return nil
        }
    }
}

/// Also protects the HTTP client handed to services beside the wall.
struct PublicWallAuthorizer: RequestAuthorizing {
    enum Scope: Sendable {
        case directory
        case wall(UUID)
        /// A visitor's gyms: the list, one gym, a section of it and a boulder.
        case gyms

        /// Only the lists take a query, and only `page`, a number.
        func permits(query: String?, path: String) -> Bool {
            guard let query else {
                return true
            }
            let isList = switch self {
            case .directory: true
            case .gyms: path == "\(VisitorGymAPI.path)/visitor"
            case .wall: false
            }
            guard isList, query.hasPrefix("page=") else {
                return false
            }
            let digits = query.dropFirst("page=".count)
            return (1...2).contains(digits.count) && digits.allSatisfy { ("0"..."9").contains($0) }
        }

        func permits(_ path: String, videos: PublicVideoAllowList) -> Bool {
            switch self {
            case .directory:
                return path == PublicWallsAPI.path
            case .wall(let id):
                let prefix = "/api/walls/\(WallPaths.id(id))/"
                if let clip = PublicVideoAllowList.clipId(in: path) {
                    return videos.contains(clip)
                }
                return path.hasPrefix(prefix) && path.count > prefix.count
                    && !path.split(separator: "/").contains("..")
            case .gyms:
                return Self.isGymRead(path)
            }
        }

        /// Matched part by part, empty ones kept, so that nothing but the four reads fits.
        private static func isGymRead(_ path: String) -> Bool {
            let parts = path.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 4, parts.prefix(3) == ["", "api", "gyms"], parts.last == "visitor" else {
                return false
            }
            let middle = Array(parts.dropFirst(3).dropLast())
            switch middle.count {
            case 0:
                return true
            case 1:
                return UUID(uuidString: middle[0]) != nil
            case 3:
                return UUID(uuidString: middle[0]) != nil && ["sections", "boulders"].contains(middle[1])
                    && UUID(uuidString: middle[2]) != nil
            default:
                return false
            }
        }
    }

    let origin: URL
    let scope: Scope
    /// The clips the wall's visit listed; only these may be fetched from `/api/beta-videos`.
    var videos = PublicVideoAllowList()

    func authorize(_ request: URLRequest) async throws -> URLRequest {
        guard request.httpMethod == "GET", request.httpBody == nil, request.httpBodyStream == nil else {
            throw APIError.status(405)
        }
        guard let url = request.url, SameOriginRedirects.allows(from: origin, to: url),
              url.user == nil, url.password == nil, scope.permits(url.path(percentEncoded: false), videos: videos),
              scope.permits(query: url.query, path: url.path(percentEncoded: false))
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
