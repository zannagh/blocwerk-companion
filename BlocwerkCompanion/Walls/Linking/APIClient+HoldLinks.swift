import Foundation

/// The link tool's routes: link two holds, break a link, and finalize the links (`/api/v1/walls/{w}/hold-links…`).
/// Each answers the wall's links as an editor reads them.
extension APIClient {
    static func holdLinksPath(_ wallId: UUID, _ rest: String = "") -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/hold-links" + rest
    }

    func holdLinks(_ wallId: UUID) async throws -> HoldLinksResponse {
        try await linkCall(Self.holdLinksPath(wallId), method: "GET")
    }

    func linkHolds(_ wallId: UUID, _ a: UUID, _ b: UUID) async throws -> HoldLinksResponse {
        try await linkCall(Self.holdLinksPath(wallId), method: "POST", body: HoldLinkRequest(holdAId: a, holdBId: b))
    }

    func unlinkHolds(_ wallId: UUID, _ a: UUID, _ b: UUID) async throws -> HoldLinksResponse {
        try await linkCall(Self.holdLinksPath(wallId, "/\(WallPaths.id(a))/\(WallPaths.id(b))"), method: "DELETE")
    }

    func finalizeHoldLinks(_ wallId: UUID, _ finalized: Bool) async throws -> HoldLinksResponse {
        try await linkCall(Self.holdLinksPath(wallId, "/finalized"), method: "PUT", body: ["finalized": finalized])
    }

    /// The answer decoded, or the instance's `{ message }` as `APIError.rejected` (400, 403, 409).
    private func linkCall(_ path: String, method: String, body: (some Encodable)? = String?.none) async throws -> HoldLinksResponse {
        let data = try body.map { try JSONEncoder().encode($0) }
        let (answer, http) = try await response(path, method: method, body: data)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        if (200..<300).contains(http.statusCode) {
            return try DocumentDecoder.decode(HoldLinksResponse.self, from: answer)
        }
        if let message = RefusalMessage.read(from: answer) {
            throw APIError.rejected(message: message)
        }
        throw APIError.status(http.statusCode)
    }
}

/// Body of `POST /api/v1/walls/{w}/hold-links`.
struct HoldLinkRequest: Codable, Hashable, Sendable {
    let holdAId: UUID
    let holdBId: UUID
}
