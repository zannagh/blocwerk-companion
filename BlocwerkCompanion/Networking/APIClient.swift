import Foundation

/// Calls one instance's JSON API with a personal API key. A 401 means the key no longer works:
/// the client reports it through `onUnauthorized` (the auth store signs out) and throws.
struct APIClient: Sendable {
    let baseURL: URL
    var authorizer: any RequestAuthorizing = AnonymousAuthorizer()
    var session: URLSession = .shared
    var followsSameOriginRedirects = true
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
    func send(
        _ path: String, method: String, body: Data? = nil, contentType: String = "application/json"
    ) async throws -> Data {
        try await checkedResponse(path, method: method, body: body, contentType: contentType).0
    }

    /// `send`'s checks, with the response's headers kept for the caller.
    func checkedResponse(
        _ path: String, method: String, body: Data? = nil, contentType: String = "application/json",
        headers: [String: String] = [:]
    ) async throws -> (Data, HTTPURLResponse) {
        let (data, http) = try await response(path, method: method, body: body, contentType: contentType, headers: headers)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        if http.statusCode == 429 {
            throw APIError.rateLimited(retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
        }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 400, let message = RefusalMessage.read(from: data) {
                throw APIError.rejected(message: message)
            }
            throw APIError.status(http.statusCode)
        }
        return (data, http)
    }

    /// The answer as it is, whatever its status: for the routes whose refusals carry a message of their own.
    func response(
        _ path: String, method: String, body: Data? = nil, contentType: String = "application/json",
        headers: [String: String] = [:], timeout: TimeInterval? = nil
    ) async throws -> (Data, HTTPURLResponse) {
        var request = request(path, method: method, headers: headers, timeout: timeout)
        if let body {
            request.httpBody = body
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        let redirects = SameOriginRedirects(enabled: followsSameOriginRedirects)
        let (data, response) = try await session.data(for: authorizer.authorize(request), delegate: redirects)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.notHTTP
        }
        UpdateRequiredSignal.observe(status: http.statusCode, body: data)
        return (data, http)
    }

    /// A request to `path` with what every call carries, not yet signed in.
    func request(_ path: String, method: String, headers: [String: String], timeout: TimeInterval?) -> URLRequest {
        var request = URLRequest(url: Self.url(for: path, on: baseURL))
        request.httpMethod = method
        if let timeout {
            request.timeoutInterval = timeout
        }
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.identifyApp()
        for (field, value) in headers {
            request.setValue(value, forHTTPHeaderField: field)
        }
        return request
    }

    /// `path` with an optional `?query`: the path is appended to the base and the query is kept as a query. Never
    /// crashes: a query with characters that do not belong there gets them encoded and loses a `#part`, and a path that
    /// cannot be built falls back to the base with the path appended as is.
    static func url(for path: String, on baseURL: URL) -> URL {
        let split = path.firstIndex(of: "?")
        let pathPart = split.map { String(path[..<$0]) } ?? path
        let query = split.map { String(path[path.index(after: $0)...]) }
        let url = baseURL.appending(path: pathPart)
        // Foundation ends the app when it is given a query that is not encoded properly.
        guard let query, let encoded = URLComponents(string: "?" + query, encodingInvalidCharacters: true)?.percentEncodedQuery,
              !encoded.isEmpty,
              var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else {
            return url
        }
        components.percentEncodedQuery = encoded
        return components.url ?? url
    }
}
