import Foundation

/// The start again routes with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPStartAgainService: StartAgainService {
    let client: APIClient

    func offer(wallId: UUID) async throws -> StartAgainOffer? {
        let answer: StartAgainAnswer? = try await client.offered(Self.path(wallId))
        return answer?.offer
    }

    func startAgain(wallId: UUID, scanId: UUID) async throws {
        try await client.wordedAction("POST", Self.path(wallId), body: ["scanId": WallPaths.id(scanId)])
    }

    static func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/start-again"
    }
}
