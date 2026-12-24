import Foundation

/// The undo routes with the device key. A refusal's `{ message }` comes back as `APIError.rejected`.
struct HTTPUpdateUndoService: UpdateUndoService {
    let client: APIClient

    func state(wallId: UUID) async throws -> UpdateUndoState? {
        try await client.offered(Self.path(wallId))
    }

    func undo(wallId: UUID, _ offer: UpdateUndoOffer) async throws {
        try await client.wordedAction(
            "POST", Self.path(wallId), body: ["recordId": WallPaths.id(offer.recordId), "version": offer.version])
    }

    static func path(_ wallId: UUID) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/update-undo"
    }
}
