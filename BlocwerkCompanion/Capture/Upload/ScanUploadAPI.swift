import Foundation

/// The instance's scan routes (`/api/walls/{wallId}/scans`): begin or resume with the manifest, the request of one
/// file, commit and state. Every call is safe to repeat; a begin with the same manifest answers what is still missing,
/// also for a scan already received.
struct ScanUploadAPI: Sendable {
    /// How long a file request may go without sending or receiving a byte before it counts as stalled. Not a cap on
    /// the whole request: a 1 GB piece on a slow uplink takes as long as it takes (the instance only drops a request
    /// under 16 kB/s). The instance cannot resume a file part way, so a cut-off file starts again from its first byte.
    static let idleTimeout: TimeInterval = 60

    let client: APIClient
    let wallId: UUID
    /// Off: files go over Wi-Fi (or a wired network) only, never over mobile data or a personal hotspot.
    var allowsCellular = true

    func begin(manifest: Data) async throws -> ScanServerState {
        try await call(scansPath, method: "POST", body: manifest)
    }

    func commit(scanId: UUID) async throws -> ScanServerState {
        try await call("\(scansPath)/\(scanId.uuidString.lowercased())/commit", method: "POST", body: Data("{}".utf8))
    }

    func state(scanId: UUID) async throws -> ScanServerState {
        try await call("\(scansPath)/\(scanId.uuidString.lowercased())", method: "GET", body: nil)
    }

    /// The `PUT` of one file, its key already in the header: a background task keeps the request as it is made here,
    /// so the key is read now, while the app is open (with the Face ID lock on it cannot be read later).
    func fileRequest(scanId: UUID, file: ScanUploadFile) async throws -> URLRequest {
        let path = "\(scansPath)/\(scanId.uuidString.lowercased())/files/\(file.name)"
        var request = URLRequest(url: APIClient.url(for: path, on: client.baseURL))
        request.httpMethod = "PUT"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue(file.sha256, forHTTPHeaderField: "X-Content-SHA256")
        request.timeoutInterval = Self.idleTimeout
        request.allowsCellularAccess = allowsCellular
        request.allowsExpensiveNetworkAccess = allowsCellular
        request.identifyApp()
        return try await client.authorizer.authorize(request)
    }

    private var scansPath: String {
        "api/walls/\(wallId.uuidString.lowercased())/scans"
    }

    /// How much of one file the instance holds: where a chunked upload goes on.
    func fileProgress(scanId: UUID, name: String) async throws -> ScanFileProgress {
        try await call(filePath(scanId, name), method: "GET", body: nil)
    }

    /// The `PUT` of one chunk (`start` up to, not including, `end`) of a large file, complete when made like
    /// `fileRequest`. The chunk's own hash goes along; the whole file's is checked by the instance with the last chunk.
    func chunkRequest(scanId: UUID, file: ScanUploadFile, start: Int64, end: Int64, chunkSha256: String) async throws -> URLRequest {
        var request = try await fileRequest(scanId: scanId, file: file)
        request.setValue(nil, forHTTPHeaderField: "X-Content-SHA256")
        request.setValue("bytes \(start)-\(end - 1)/\(file.bytes)", forHTTPHeaderField: "Content-Range")
        request.setValue(chunkSha256, forHTTPHeaderField: "X-Chunk-SHA256")
        return request
    }

    /// The `PUT` of a pack of small files, complete when made like `fileRequest`.
    func packRequest(scanId: UUID) async throws -> URLRequest {
        var request = URLRequest(url: APIClient.url(for: "\(scansPath)/\(scanId.uuidString.lowercased())/packs", on: client.baseURL))
        request.httpMethod = "PUT"
        request.setValue("application/octet-stream", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = Self.idleTimeout
        request.allowsCellularAccess = allowsCellular
        request.allowsExpensiveNetworkAccess = allowsCellular
        request.identifyApp()
        return try await client.authorizer.authorize(request)
    }

    private func filePath(_ scanId: UUID, _ name: String) -> String {
        "\(scansPath)/\(scanId.uuidString.lowercased())/files/\(name)"
    }

    private func call<Answer: Decodable>(_ path: String, method: String, body: Data?) async throws -> Answer {
        let data: Data
        let http: HTTPURLResponse
        do {
            (data, http) = try await client.response(path, method: method, body: body)
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw ScanUploadError.transport(error)
        }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401 {
                await client.onUnauthorized()
            }
            throw ScanUploadError.answer(
                status: http.statusCode, body: data,
                retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
        }
        guard let answer = try? JSONDecoder().decode(Answer.self, from: data) else {
            throw ScanUploadError.unexpectedAnswer
        }
        return answer
    }
}
