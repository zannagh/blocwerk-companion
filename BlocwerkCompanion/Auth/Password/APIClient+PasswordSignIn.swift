import Foundation

/// The instance's password sign-in (shape: the server's `docs/companion-api.md`).
extension APIClient {
    /// `POST /api/device-link/password`: trades a username (or e-mail) and password, and the code when asked
    /// for, for this iPhone's key. Sent without a key.
    func passwordSignIn(_ request: PasswordSignInRequest) async throws(PasswordSignInError) -> IssuedKey {
        let body = (try? JSONEncoder().encode(request)) ?? Data()
        let data: Data
        let http: HTTPURLResponse
        do {
            (data, http) = try await response("/api/device-link/password", method: "POST", body: body)
        } catch {
            throw .network
        }
        guard (200..<300).contains(http.statusCode) else {
            throw Self.passwordRefusal(http, data)
        }
        guard let issued = try? JSONDecoder().decode(IssuedKey.self, from: data) else {
            throw .unexpected(http.statusCode)
        }
        return issued
    }

    static func passwordRefusal(_ http: HTTPURLResponse, _ data: Data) -> PasswordSignInError {
        let refusal = try? JSONDecoder().decode(AppleRefusal.self, from: data)
        switch (http.statusCode, refusal?.error) {
        case (400, "invalid_grant"):
            return .invalidGrant
        case (400, "totp_required"):
            return .totpRequired
        case (400, "invalid_totp"):
            return .invalidTotp
        case (400, "last_recovery_code"):
            return .lastRecoveryCode(refusal?.message)
        case (400, "invalid_request"):
            return .invalidRequest
        case (403, _):
            return refusal?.message.map(PasswordSignInError.refused) ?? .unexpected(403)
        case (404, _):
            return .turnedOff
        case (429, _):
            return .rateLimited
        default:
            return .unexpected(http.statusCode)
        }
    }
}
