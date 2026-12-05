import Foundation

/// Sends files with an ordinary session while the app is open: the small files of a scan, thousands of depth and
/// confidence maps, which a background session would take one by one. Follows the mobile data setting it is made with.
struct ForegroundScanFileSender: ScanFileSending {
    let session: URLSession

    init(allowsCellular: Bool) {
        let configuration = URLSessionConfiguration.default
        configuration.allowsCellularAccess = allowsCellular
        configuration.allowsExpensiveNetworkAccess = allowsCellular
        configuration.waitsForConnectivity = false
        configuration.httpMaximumConnectionsPerHost = 8
        configuration.timeoutIntervalForRequest = ScanUploadAPI.idleTimeout
        session = URLSession(configuration: configuration)
    }

    init(session: URLSession) {
        self.session = session
    }

    func send(
        _ request: URLRequest, file: ScanUploadFile, progress: @escaping @Sendable (Int64) -> Void
    ) async throws -> ScanFileAnswer {
        let delegate = ScanSendDelegate(progress: progress)
        let (data, response) = try await session.upload(for: request, fromFile: file.url, delegate: delegate)
        guard let http = response as? HTTPURLResponse else {
            throw ScanUploadError.unexpectedAnswer
        }
        if let final = http.url, !SameOriginRedirects.allows(from: request.url, to: final) {
            throw ScanUploadError.unexpectedAnswer
        }
        return ScanFileAnswer(
            status: http.statusCode, body: data, retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
    }
}
