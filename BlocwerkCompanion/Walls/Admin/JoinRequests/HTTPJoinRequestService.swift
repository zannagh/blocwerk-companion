import Foundation

/// The request routes with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPJoinRequestService: JoinRequestService {
    let client: APIClient

    private struct Decided: Decodable {}

    func pending(wallId: UUID) async throws -> [JoinRequest]? {
        try await list(wallId, "pending")
    }

    func blocked(wallId: UUID) async throws -> [BlockedRequester]? {
        try await list(wallId, "blocked")
    }

    func decide(wallId: UUID, requestId: UUID, _ decision: JoinRequestDecision) async throws {
        let path = "\(AccessRequestAPI.path(wallId))/\(WallPaths.id(requestId))/decision"
        let _: Decided = try await client.worded("POST", path, body: ["action": decision])
    }

    func unblock(wallId: UUID, requestId: UUID) async throws {
        let path = "\(AccessRequestAPI.path(wallId))/\(WallPaths.id(requestId))/unblock"
        let _: Decided = try await client.worded("POST", path)
    }

    private func list<Item: Decodable>(_ wallId: UUID, _ which: String) async throws -> [Item]? {
        let (data, http) = try await client.response("\(AccessRequestAPI.path(wallId))/\(which)", method: "GET")
        switch http.statusCode {
        case 200..<300:
            return try DocumentDecoder.decode([Item].self, from: data)
        case 401:
            await client.onUnauthorized()
            throw APIError.unauthorized
        case 403, 404:
            // Public walls are switched off, the wall is not the reader's to decide for, or the server is older.
            return nil
        default:
            throw APIError.status(http.statusCode)
        }
    }
}
