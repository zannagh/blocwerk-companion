import Foundation

/// The visitor link routes (`/api/v1/visit/{token}`) on the link's own instance. Its cookies live in its own jar, for
/// that instance only: the antiforgery cookie the read sets goes back with the start, and the start's visit cookie is
/// what the guest's web view then browses the wall with. The session itself keeps no cookies. With `authorizer` (this
/// device is signed in there) the instance answers for the account.
struct VisitAPI: Sendable {
    let origin: URL
    var authorizer: (any RequestAuthorizing)?
    let session: URLSession
    let jar: VisitCookieJar

    init(origin: URL, authorizer: (any RequestAuthorizing)? = nil, session: URLSession? = nil) {
        self.origin = origin
        self.authorizer = authorizer
        self.session = session ?? Self.plainSession()
        jar = VisitCookieJar(origin: origin)
    }

    /// For a link opened in the app: with the key this device holds for the link's own instance, if any (also when
    /// another instance is active), so a member is never treated as a guest.
    static func forLink(_ link: VisitLink, keyFor: @escaping @Sendable (URL) async throws -> String?) -> VisitAPI {
        let instance = link.instance
        return VisitAPI(origin: link.origin, authorizer: StoredKeyAuthorizer { try await keyFor(instance) })
    }

    /// No shared or stored cookies: the jar handles the instance's own. `requestTimeout` replaces the system's 60 s.
    static func plainSession(requestTimeout: TimeInterval? = nil) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        if let requestTimeout {
            configuration.timeoutIntervalForRequest = requestTimeout
        }
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.httpCookieAcceptPolicy = .never
        return URLSession(configuration: configuration)
    }

    static func path(_ token: String, start: Bool = false) -> String {
        "/api/v1/visit/\(token)" + (start ? "/start" : "")
    }

    func read(_ token: String) async throws -> VisitLinkResponse {
        let (data, status) = try await send(URLRequest(url: APIClient.url(for: Self.path(token), on: origin)))
        guard status == 200 else {
            throw APIError.status(status)
        }
        return try DocumentDecoder.decode(VisitLinkResponse.self, from: data)
    }

    /// Starts the visit: GoToWall with the wall and the visit's end, or (409) the state the link is in now.
    func start(_ token: String, claim: UUID, antiforgery: VisitAntiforgery?) async throws -> VisitLinkResponse {
        var request = URLRequest(url: APIClient.url(for: Self.path(token, start: true), on: origin))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["claim": claim.uuidString.lowercased()])
        if let antiforgery, let value = antiforgery.token {
            request.setValue(value, forHTTPHeaderField: antiforgery.header)
        }
        let (data, status) = try await send(request)
        switch status {
        case 200, 409:
            return try DocumentDecoder.decode(VisitLinkResponse.self, from: data)
        case 400:
            throw APIError.rejected(message: RefusalMessage.read(from: data) ?? "The instance refused the visit.")
        default:
            throw APIError.status(status)
        }
    }

    /// The cookies the instance set for its own origin (the visit cookie among them).
    var cookies: [HTTPCookie] {
        jar.cookies
    }

    private func send(_ request: URLRequest) async throws -> (Data, Int) {
        var request = request
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.identifyApp()
        let signed = try await authorizer?.authorize(jar.attach(to: request)) ?? jar.attach(to: request)
        let (data, response) = try await session.data(for: signed, delegate: SameOriginRedirects())
        guard let http = response as? HTTPURLResponse else {
            return (data, 0)
        }
        jar.take(http)
        UpdateRequiredSignal.observe(status: http.statusCode, body: data)
        return (data, http.statusCode)
    }
}
