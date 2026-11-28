import Foundation

/// Calls one instance's JSON API with a personal API key. A 401 means the key no longer works:
/// the client reports it through `onUnauthorized` (the auth store signs out) and throws.
struct APIClient: Sendable {
    let baseURL: URL
    var authorizer: any RequestAuthorizing = AnonymousAuthorizer()
    var session: URLSession = .shared
    var onUnauthorized: @Sendable () async -> Void = {}

    func get<Response: Decodable>(_ path: String, as type: Response.Type = Response.self) async throws -> Response {
        let data = try await send(path, method: "GET")
        return try JSONDecoder().decode(Response.self, from: data)
    }

    func post<Body: Encodable, Response: Decodable>(
        _ path: String, body: Body, as type: Response.Type = Response.self
    ) async throws -> Response {
        let data = try await send(path, method: "POST", body: JSONEncoder().encode(body))
        return try JSONDecoder().decode(Response.self, from: data)
    }

    @discardableResult
    func send(_ path: String, method: String, body: Data? = nil) async throws -> Data {
        var request = URLRequest(url: Self.url(for: path, on: baseURL))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let (data, response) = try await session.data(for: authorizer.authorize(request), delegate: SameOriginRedirects())
        guard let http = response as? HTTPURLResponse else {
            throw APIError.notHTTP
        }
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.status(http.statusCode)
        }
        return data
    }

    /// `path` with an optional `?query`: the path is appended to the base, the query is kept as a query.
    static func url(for path: String, on baseURL: URL) -> URL {
        let parts = path.split(separator: "?", maxSplits: 1).map(String.init)
        let url = baseURL.appending(path: parts[0])
        guard parts.count == 2, var components = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            return url
        }
        components.percentEncodedQuery = parts[1]
        return components.url ?? url
    }
}
