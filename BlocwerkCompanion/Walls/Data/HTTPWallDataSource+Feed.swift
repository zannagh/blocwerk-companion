import Foundation

/// The feed routes, signed like every other request with the device key. A 401 signs out through the client.
extension HTTPWallDataSource: WallFeedSource {
    func changes(wallId: UUID, after: String?) async throws(FeedError) -> FeedChanges {
        try await page("/api/walls/\(WallPaths.id(wallId))/changes", after: after)
    }

    func myChanges(after: String?) async throws(FeedError) -> FeedChanges {
        try await page("/api/v1/me/changes", after: after)
    }

    func stream(wallId: UUID, after: String?) -> AsyncThrowingStream<SSEEvent, any Error> {
        let path = "/api/walls/\(WallPaths.id(wallId))/feed/stream"
        return AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    var request = feedRequest(path, after: after, accept: "text/event-stream")
                    request.timeoutInterval = 600
                    let authorized = try await client.authorizer.authorize(request)
                    let (bytes, response) = try await client.session.bytes(for: authorized, delegate: SameOriginRedirects())
                    try await check(response)
                    var lines = SSELineReader()
                    var parser = SSEParser()
                    for try await byte in bytes {
                        if let line = lines.feed(byte), let event = parser.feed(line) {
                            continuation.yield(event)
                        }
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: Self.feedError(error))
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func page(_ path: String, after: String?) async throws(FeedError) -> FeedChanges {
        do {
            let request = try await client.authorizer.authorize(feedRequest(path, after: after, accept: "application/json"))
            let (data, response) = try await client.session.data(for: request, delegate: SameOriginRedirects())
            if let http = response as? HTTPURLResponse {
                UpdateRequiredSignal.observe(status: http.statusCode, body: data)
            }
            try await check(response)
            return try DocumentDecoder.decode(FeedChanges.self, from: data)
        } catch {
            throw Self.feedError(error)
        }
    }

    private func feedRequest(_ path: String, after: String?, accept: String) -> URLRequest {
        var parts = URLComponents(url: client.baseURL.appending(path: path), resolvingAgainstBaseURL: false)
        if let after {
            parts?.queryItems = [URLQueryItem(name: "after", value: after)]
        }
        var request = URLRequest(url: parts?.url ?? client.baseURL.appending(path: path))
        request.setValue(accept, forHTTPHeaderField: "Accept")
        request.identifyApp()
        if let after {
            request.setValue(after, forHTTPHeaderField: "Last-Event-ID")
        }
        return request
    }

    private func check(_ response: URLResponse) async throws {
        guard let http = response as? HTTPURLResponse else {
            throw FeedError.network
        }
        switch http.statusCode {
        case 200..<300:
            return
        case 401:
            await client.onUnauthorized()
            throw FeedError.refused(401)
        case 403, 410, UpdateRequiredSignal.status:
            throw FeedError.refused(http.statusCode)
        case 429:
            throw FeedError.rateLimited(http.value(forHTTPHeaderField: "Retry-After").flatMap(Double.init))
        default:
            throw FeedError.http(http.statusCode)
        }
    }

    private static func feedError(_ error: any Error) -> FeedError {
        if let known = error as? FeedError {
            return known
        }
        if error is DecodingError {
            return .http(200)
        }
        return .network
    }
}
