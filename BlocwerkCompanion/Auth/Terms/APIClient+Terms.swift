import Foundation

extension APIClient {
    /// Agrees to the community rules for the key's account; the instance answers 204, also when it already agreed.
    func acceptTerms() async throws {
        try await send("api/v1/me/terms", method: "POST")
    }
}
