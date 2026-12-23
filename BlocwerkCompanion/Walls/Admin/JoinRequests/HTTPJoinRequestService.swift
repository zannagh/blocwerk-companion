import Foundation

/// The request routes with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPJoinRequestService: JoinRequestService {
    let client: APIClient

    private struct Decided: Decodable {}

    func pending(wallId: UUID) async throws -> [JoinRequest]? {
        let (data, http) = try await client.response("\(AccessRequestAPI.path(wallId))/pending", method: "GET")
        switch http.statusCode {
        case 200..<300:
            return try DocumentDecoder.decode([JoinRequest].self, from: data)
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

    func decide(wallId: UUID, requestId: UUID, _ decision: JoinRequestDecision) async throws {
        let path = "\(AccessRequestAPI.path(wallId))/\(WallPaths.id(requestId))/decision"
        let _: Decided = try await client.worded("POST", path, body: ["action": decision])
    }
}
