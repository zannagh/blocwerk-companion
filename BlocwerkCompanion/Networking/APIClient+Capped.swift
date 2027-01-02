import Foundation

extension APIClient {
    /// A GET whose answer is data from outside with a limit: broken off while it loads when it announces or sends more
    /// than `maxBytes`, or when it takes longer than `longest` in all (`silence` is the longest pause). Signed in and
    /// redirected as every call is. No `URLCache` keeps it, so signing out leaves no copy behind.
    func cappedResponse(
        _ path: String, headers: [String: String], silence: TimeInterval, longest: Duration, maxBytes: Int
    ) async throws -> (Data, HTTPURLResponse) {
        let request = try await authorizer.authorize(
            request(path, method: "GET", headers: headers, timeout: silence))
        let configuration = session.configuration
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        let uncached = URLSession(configuration: configuration)
        defer { uncached.invalidateAndCancel() }
        let redirects = SameOriginRedirects(enabled: followsSameOriginRedirects)
        return try await withThrowingTaskGroup(of: (Data, HTTPURLResponse).self) { group in
            group.addTask {
                try await Self.collected(request, on: uncached, redirects: redirects, maxBytes: maxBytes)
            }
            group.addTask {
                try await Task.sleep(for: longest)
                throw ResponseLimitError.tooSlow
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else {
                throw CancellationError()
            }
            return first
        }
    }

    private static func collected(
        _ request: URLRequest, on session: URLSession, redirects: SameOriginRedirects, maxBytes: Int
    ) async throws -> (Data, HTTPURLResponse) {
        let (stream, response) = try await session.bytes(for: request, delegate: redirects)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.notHTTP
        }
        // -1 where nothing is announced.
        guard http.expectedContentLength <= maxBytes else {
            throw ResponseLimitError.tooLarge
        }
        var bytes: [UInt8] = []
        bytes.reserveCapacity(max(0, Int(http.expectedContentLength)))
        for try await byte in stream {
            guard bytes.count < maxBytes else {
                throw ResponseLimitError.tooLarge
            }
            bytes.append(byte)
        }
        let data = Data(bytes)
        UpdateRequiredSignal.observe(status: http.statusCode, body: data)
        return (data, http)
    }
}
