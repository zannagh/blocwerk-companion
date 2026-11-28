import Foundation

struct APIProfileService: ProfileService {
    static let path = "/api/v1/me/profile"

    let client: APIClient

    var cacheIdentity: String {
        WallCaches.partition(for: client.baseURL)
    }

    func profile() async throws -> MeProfile {
        try await client.getDocument(Self.path)
    }

    func update(_ patch: ProfilePatch) async throws -> MeProfile {
        let data = try await client.send(Self.path, method: "PATCH", body: JSONEncoder().encode(patch))
        return try DocumentDecoder.decode(MeProfile.self, from: data)
    }

    func walls() async throws -> [MeWall] {
        try await client.getDocument(WallPaths.meWalls)
    }

    func member(_ id: UUID, windowDays: Int, groupBy: String) async throws -> UserProfile? {
        try await client.getOptional(
            "/api/v1/users/\(WallPaths.id(id))?windowDays=\(windowDays)&groupBy=\(groupBy)")
    }

    func setAvatar(_ image: Data, contentType: String) async throws -> MeProfile {
        let data = try await client.send(ActivityPaths.avatar, method: "PUT", body: image, contentType: contentType)
        return try DocumentDecoder.decode(MeProfile.self, from: data)
    }

    func removeAvatar() async throws -> MeProfile {
        try DocumentDecoder.decode(MeProfile.self, from: try await client.send(ActivityPaths.avatar, method: "DELETE"))
    }

    func appleNonce() async throws -> String {
        try await client.appleNonce()
    }

    func linkApple(identityToken: String, nonce: String) async throws {
        try await client.linkApple(AppleLinkRequest(identityToken: identityToken, nonce: nonce))
    }

    func unlinkApple() async throws {
        try await client.unlinkApple()
    }

    func security() async throws -> AccountSecurity {
        try await client.getDocument("/api/v1/me/security")
    }
}
