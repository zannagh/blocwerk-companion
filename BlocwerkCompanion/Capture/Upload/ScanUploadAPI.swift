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
        return try await client.authorizer.authorize(request)
    }

    private var scansPath: String {
        "api/walls/\(wallId.uuidString.lowercased())/scans"
    }

    private func call(_ path: String, method: String, body: Data?) async throws -> ScanServerState {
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
        guard let state = try? JSONDecoder().decode(ScanServerState.self, from: data) else {
            throw ScanUploadError.unexpectedAnswer
        }
        return state
    }
}
