import Foundation

/// The panel update over the routes of the server's `docs/automation-api.md`, with the device key (a personal key
/// with write access).
struct HTTPPanelUpdateService: PanelUpdateService {
    let client: APIClient

    func begin(_ wallId: UUID) async throws -> PanelUpdateRun {
        try await decoded(send("POST", base(wallId)))
    }

    func run(_ wallId: UUID, runId: UUID) async throws -> PanelUpdateRun {
        try await decoded(send("GET", "\(base(wallId))/\(WallPaths.id(runId))"))
    }

    func upload(runId: UUID, name: String, jpeg: Data) async throws -> PanelFileAnswer {
        let path = "/api/refreshes/\(WallPaths.id(runId))/files?name=\(name)"
        return try await decoded(send("POST", path, body: jpeg, contentType: "application/octet-stream"))
    }

    func sort(_ wallId: UUID, runId: UUID) async throws {
        _ = try await send("POST", "\(base(wallId))/\(WallPaths.id(runId))/sort")
    }

    func start(_ wallId: UUID, runId: UUID, _ request: PanelStartRequest) async throws {
        _ = try await send("POST", "\(base(wallId))/\(WallPaths.id(runId))/start", body: JSONEncoder().encode(request))
    }

    private func base(_ wallId: UUID) -> String {
        "/api/walls/\(WallPaths.id(wallId))/refresh"
    }

    private func decoded<T: Decodable>(_ data: Data) throws -> T {
        do {
            return try DocumentDecoder.decode(T.self, from: data)
        } catch {
            throw PanelUpdateError.notAvailable
        }
    }

    private func send(
        _ method: String, _ path: String, body: Data? = nil, contentType: String = "application/json"
    ) async throws -> Data {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await client.response(path, method: method, body: body, contentType: contentType)
        } catch {
            throw PanelUpdateError.offline
        }
        let message = try? JSONDecoder().decode(MarkRefusal.self, from: data).message
        switch response.statusCode {
        case 200..<300:
            return data
        case 401:
            await client.onUnauthorized()
            throw PanelUpdateError.refused("This iPhone was signed out. Sign in again.")
        case 403:
            throw PanelUpdateError.refused(message ?? "Only the wall's admins can send panel photos.")
        case 404, 405:
            throw message == nil ? PanelUpdateError.notAvailable : PanelUpdateError.otherUpdate
        default:
            throw PanelUpdateError.refused(message ?? "The instance refused this (\(response.statusCode)).")
        }
    }
}
