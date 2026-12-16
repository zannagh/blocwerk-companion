import Foundation

/// A scan-made model waiting for confirmation (`/api/v1/walls/{w}/scans/{s}/proposed-model`, `…/confirm`, `…/discard`). A
/// 409 (nothing waits any more, another model meanwhile, an open update) is `conflict`, with the instance's words.
extension HTTPWallAdminService {
    func proposedModel(_ wallId: UUID, scanId: UUID) async throws -> ScanModelProposal {
        let data = try await send("GET", proposal(wallId, scanId), conflicts: true)
        return try DocumentDecoder.decode(ScanModelProposal.self, from: data)
    }

    func confirmProposal(_ wallId: UUID, scanId: UUID, _ confirmation: ScanModelConfirmation) async throws {
        try await send("POST", proposal(wallId, scanId) + "/confirm", body: try JSONEncoder().encode(confirmation), conflicts: true)
    }

    func discardProposal(_ wallId: UUID, scanId: UUID) async throws {
        try await send("POST", proposal(wallId, scanId) + "/discard", conflicts: true)
    }

    private func proposal(_ wallId: UUID, _ scanId: UUID) -> String {
        wall(wallId, "scans/\(WallPaths.id(scanId))/proposed-model")
    }
}
