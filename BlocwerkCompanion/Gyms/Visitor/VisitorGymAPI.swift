import Foundation

/// The gyms as a signed-out visitor reads them (`/api/gyms/…/visitor`) on the active instance: no key, no cookie,
/// and nothing kept. Each read is nil for what is not there to be seen (404, also an instance without the routes).
struct VisitorGymAPI: Sendable {
    static let path = "/api/gyms"
    private static let session = VisitAPI.plainSession(requestTimeout: DemoAPI.requestTimeout)

    let instance: URL
    private let client: APIClient
    /// How long a 429 may make a read wait.
    var longestWait: TimeInterval = 30

    init(instance: URL, session: URLSession? = nil) {
        self.instance = instance
        client = APIClient(
            baseURL: instance, authorizer: PublicWallAuthorizer(origin: instance, scope: .gyms),
            session: session ?? Self.session, followsSameOriginRedirects: false)
    }

    /// The gyms by name, the first page being 0.
    func gyms(page: Int) async throws -> VisitorGymsPage? {
        try await get("\(Self.path)/visitor?page=\(page)")
    }

    func gym(_ id: UUID) async throws -> VisitorGym? {
        try await get("\(Self.path)/\(WallPaths.id(id))/visitor")
    }

    func section(_ id: UUID, in gymId: UUID) async throws -> VisitorGymSection? {
        try await get("\(Self.path)/\(WallPaths.id(gymId))/sections/\(WallPaths.id(id))/visitor")
    }

    func boulder(_ id: UUID, in gymId: UUID) async throws -> VisitorGymBoulderAnswer? {
        try await get("\(Self.path)/\(WallPaths.id(gymId))/boulders/\(WallPaths.id(id))/visitor")
    }

    /// A 429 is waited out once; every other answer but 200 and 404 is a failure.
    private func get<Answer: Decodable>(_ path: String, retried: Bool = false) async throws -> Answer? {
        let (data, http) = try await client.response(path, method: "GET")
        switch http.statusCode {
        case 200:
            return try DocumentDecoder.decode(Answer.self, from: data)
        case 404:
            return nil
        case 429 where !retried:
            let seconds = http.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init) ?? 1
            try await Task.sleep(for: .seconds(min(max(seconds, 0), longestWait)))
            return try await get(path, retried: true)
        default:
            throw APIError.status(http.statusCode)
        }
    }
}
