import Foundation

/// The instance routes sign-in uses, on top of `APIClient`.
extension APIClient {
    func exchange(code: String, link: DeviceLink) async throws -> IssuedKey {
        let body = TokenRequest(code: code, codeVerifier: link.pkce.verifier, device: link.device)
        return try await post("api/device-link/token", body: body)
    }

    func account() async throws -> Account {
        try await get("api/v1/me/account")
    }

    func avatar(at path: String) async throws -> Data {
        try await send(path, method: "GET")
    }

    /// Revokes the key this client signs with.
    func revokeOwnKey() async throws {
        try await send("api/v1/me/api-key", method: "DELETE")
    }
}
