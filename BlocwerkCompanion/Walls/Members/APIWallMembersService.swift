import Foundation

struct APIWallMembersService: WallMembersService {
    let client: APIClient

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    func members(of wallId: UUID) async throws -> [WallMember] {
        try await client.getDocument("/api/v1/walls/\(WallPaths.id(wallId))/members")
    }

    func inviteLink(for wallId: UUID) async throws -> WallShareLink {
        try await post("/api/v1/walls/\(WallPaths.id(wallId))/invite-link")
    }

    func visitLink(for wallId: UUID) async throws -> WallShareLink {
        try await post("/api/v1/walls/\(WallPaths.id(wallId))/visit-links")
    }

    func join(token: String) async throws -> JoinedWall {
        let encoded = token.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? token
        return try await post("/api/v1/join/\(encoded)")
    }

    func preview(token: String) async throws -> JoinPreview? {
        let encoded = token.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? token
        return try await client.getOptional("/api/v1/join/\(encoded)")
    }

    private func post<Response: Decodable>(_ path: String) async throws -> Response {
        try DocumentDecoder.decode(Response.self, from: try await client.send(path, method: "POST"))
    }
}
