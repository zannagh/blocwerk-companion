import Foundation

/// The instance's Apple routes (shapes: the server's `docs/companion-api.md`).
extension APIClient {
    /// `POST /api/device-link/apple/nonce`: a one-time nonce to hash into the Apple request.
    func appleNonce() async throws(AppleSignInError) -> String {
        let (data, http) = try await appleResponse("/api/device-link/apple/nonce", method: "POST", body: Data("{}".utf8))
        guard (200..<300).contains(http.statusCode) else {
            throw Self.refusal(http, data)
        }
        guard let answer = try? JSONDecoder().decode(AppleNonceAnswer.self, from: data) else {
            throw .unexpected(http.statusCode)
        }
        return answer.nonce
    }

    /// `POST /api/device-link/apple`: trades Apple's token for this iPhone's key.
    func appleSignIn(_ request: AppleSignInRequest) async throws(AppleSignInError) -> IssuedKey {
        let body = (try? JSONEncoder().encode(request)) ?? Data()
        let (data, http) = try await appleResponse("/api/device-link/apple", method: "POST", body: body)
        guard (200..<300).contains(http.statusCode) else {
            throw Self.refusal(http, data)
        }
        guard let issued = try? JSONDecoder().decode(IssuedKey.self, from: data) else {
            throw .unexpected(http.statusCode)
        }
        return issued
    }

    /// `POST /api/v1/me/apple` (device key): links the Apple ID to this account. 204.
    func linkApple(_ request: AppleLinkRequest) async throws(AppleSignInError) {
        let body = (try? JSONEncoder().encode(request)) ?? Data()
        let (data, http) = try await appleResponse("/api/v1/me/apple", method: "POST", body: body)
        guard (200..<300).contains(http.statusCode) else {
            throw Self.refusal(http, data)
        }
    }

    /// `DELETE /api/v1/me/apple` (device key): unlinks the Apple ID. 204.
    func unlinkApple() async throws(AppleSignInError) {
        let (data, http) = try await appleResponse("/api/v1/me/apple", method: "DELETE", body: nil)
        guard (200..<300).contains(http.statusCode) else {
            throw Self.refusal(http, data)
        }
    }

    private func appleResponse(_ path: String, method: String, body: Data?) async throws(AppleSignInError) -> (Data, HTTPURLResponse) {
        do {
            let (data, http) = try await response(path, method: method, body: body)
            if http.statusCode == 401, authorizer is BearerAuthorizer {
                await onUnauthorized()
            }
            return (data, http)
        } catch {
            throw .network
        }
    }

    static func refusal(_ http: HTTPURLResponse, _ data: Data) -> AppleSignInError {
        let refusal = try? JSONDecoder().decode(AppleRefusal.self, from: data)
        switch http.statusCode {
        case 404:
            return .notLinked(refusal?.message ?? "No Blocwerk account is linked to this Apple ID.")
        case 400 where refusal?.error == "invalid_grant":
            return .invalidGrant
        case 400, 403, 409:
            return refusal?.message.map(AppleSignInError.refused) ?? .unexpected(http.statusCode)
        case 429:
            return .rateLimited
        default:
            return .unexpected(http.statusCode)
        }
    }
}
