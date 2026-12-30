import Foundation

/// The admin pages over the device-key routes (`/api/v1/walls/{w}/settings`, `photo`, `members/…`, `leave`,
/// `invite-link/rotate`, `scan-mode`, `scans/…`, `POST` and `DELETE /api/v1/walls`), signed by the instance's API client. A
/// refusal's `{ message }` is shown as it is; a 404 or 405 on a route this instance lacks says the app cannot do that yet, and a
/// 429 adds when to try again.
struct HTTPWallAdminService: WallAdminService {
    let client: APIClient

    func settings(_ wallId: UUID) async throws -> WallSettings {
        try await call("GET", wall(wallId, "settings"))
    }

    func change(_ wallId: UUID, _ change: WallSettingsChange) async throws -> WallSettings {
        try await call("PATCH", wall(wallId, "settings"), body: change)
    }

    func setInBetweenGrades(_ wallId: UUID, allowed: Bool) async throws -> WallSettings {
        try await call("PUT", wall(wallId, "in-between-grades"), body: ["allowed": allowed])
    }

    func uploadPhoto(_ wallId: UUID, data: Data, contentType: String, autoDetect: Bool, requestId: UUID) async throws -> String {
        let path = wall(wallId, "photo?clientRequestId=\(WallPaths.id(requestId))&autoDetect=\(autoDetect)")
        let answer: PhotoAnswer = try await call("PUT", path, raw: data, contentType: contentType)
        return answer.photoSha
    }

    func createWall(_ request: WallCreateRequest) async throws -> WallCreated {
        try await call("POST", "/api/v1/walls", body: request)
    }

    func setRole(_ wallId: UUID, userId: UUID, role: WallRole) async throws {
        try await send("PUT", wall(wallId, "members/\(WallPaths.id(userId))/role"), body: try JSONEncoder().encode(["role": role.rawValue]))
    }

    func removeMember(_ wallId: UUID, userId: UUID) async throws {
        try await send("DELETE", wall(wallId, "members/\(WallPaths.id(userId))"))
    }

    func rotateInvite(_ wallId: UUID) async throws -> WallShareLink {
        try await call("POST", wall(wallId, "invite-link/rotate"))
    }

    func scanSettings(_ wallId: UUID) async throws -> WallScanSettings {
        try await call("GET", wall(wallId, "scan-mode"))
    }

    func deleteScan(_ wallId: UUID, scanId: UUID) async throws {
        try await send("DELETE", wall(wallId, "scans/\(WallPaths.id(scanId))"))
    }

    func deleteWall(_ wallId: UUID, confirmingName name: String) async throws {
        try await send("DELETE", "/api/v1/walls/\(WallPaths.id(wallId))", body: try JSONEncoder().encode(["confirmName": name]))
    }

    func leaveWall(_ wallId: UUID, keepBetaVideos: Bool) async throws {
        // Explicit either way: the instance deletes the leaver's beta videos when this is left out.
        try await send("POST", wall(wallId, "leave?deleteBetaVideos=\(!keepBetaVideos)"))
    }

    /// A machine route, not under `/api/v1`. The photos of a large wall take a while to read.
    func suggestHoldColors(_ wallId: UUID) async throws -> HoldColorSuggestion {
        try await client.worded("POST", "/api/walls/\(WallPaths.id(wallId))/holds/suggest-colors", timeout: 300)
    }

    func linkedHoldWinner(_ wallId: UUID) async throws -> LinkedHoldWinner {
        try await call("GET", wall(wallId, "linked-hold-winner"))
    }

    func setLinkedHoldWinner(_ wallId: UUID, panel: LinkedHoldCell?) async throws -> LinkedHoldWinner {
        try await call("PUT", wall(wallId, "linked-hold-winner"), body: LinkedHoldWinnerChoice(panel: panel))
    }

    func wall(_ wallId: UUID, _ rest: String) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/\(rest)"
    }

    func call<T: Decodable>(_ method: String, _ path: String, body: some Encodable) async throws -> T {
        try await call(method, path, raw: try JSONEncoder().encode(body), contentType: "application/json")
    }

    func call<T: Decodable>(
        _ method: String, _ path: String, raw: Data? = nil, contentType: String? = nil
    ) async throws -> T {
        let data = try await send(method, path, body: raw, contentType: contentType)
        return try DocumentDecoder.decode(T.self, from: data)
    }

    @discardableResult
    func send(
        _ method: String, _ path: String, body: Data? = nil, contentType: String? = "application/json",
        conflicts: Bool = false
    ) async throws -> Data {
        var request = URLRequest(url: APIClient.url(for: path, on: client.baseURL))
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.identifyApp()
        if let body {
            request.httpBody = body
            request.setValue(contentType, forHTTPHeaderField: "Content-Type")
        }
        let (data, response): (Data, URLResponse)
        do {
            (data, response) = try await client.session.data(
                for: try await client.authorizer.authorize(request), delegate: SameOriginRedirects())
        } catch {
            throw WallAdminError.offline
        }
        UpdateRequiredSignal.observe(status: (response as? HTTPURLResponse)?.statusCode ?? 0, body: data)
        if conflicts, (response as? HTTPURLResponse)?.statusCode == 409 {
            throw WallAdminError.conflict(AdminRefusalText.read(from: data) ?? "The instance refused this (409).")
        }
        try await Self.check(response, data: data, client: client)
        return data
    }

    private static func check(_ response: URLResponse, data: Data, client: APIClient) async throws {
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200..<300:
            return
        case 401:
            await client.onUnauthorized()
            throw WallAdminError.refused("This device was signed out. Sign in again.")
        case 404 where AdminRefusalText.read(from: data) == nil, 405:
            throw WallAdminError.notAvailable
        case 429:
            let wait = (response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Retry-After")
            throw WallAdminError.refused(RetryAfterText.refusal(RefusalMessage.read(from: data), header: wait))
        case 500...:
            throw WallAdminError.failed(AdminRefusalText.read(from: data) ?? "The instance could not do this (\(status)).")
        default:
            throw WallAdminError.refused(AdminRefusalText.read(from: data) ?? "The instance refused this (\(status)).")
        }
    }
}
