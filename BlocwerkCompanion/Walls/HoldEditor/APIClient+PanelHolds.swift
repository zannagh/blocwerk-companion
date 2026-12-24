import Foundation

/// The per-panel hold editor's routes: the panel's holds, and saving the editor's changes as one batch.
extension APIClient {
    static func panelHoldsPath(_ wallId: UUID, panelId: UUID, batch: Bool = false) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/panels/\(WallPaths.id(panelId))/holds" + (batch ? "/batch" : "")
    }

    func panelHolds(_ wallId: UUID, panelId: UUID) async throws -> [PanelHold] {
        try await getDocument(Self.panelHoldsPath(wallId, panelId: panelId))
    }

    /// Saves the batch: what was saved, or where it stopped and what stays saved. A refusal before anything was written
    /// (400, 403, 404) throws with the instance's message.
    func savePanelHolds(_ wallId: UUID, panelId: UUID, _ batch: PanelHoldBatch) async throws -> PanelHoldOutcome {
        let body = try JSONEncoder().encode(batch)
        let (data, http) = try await response(Self.panelHoldsPath(wallId, panelId: panelId, batch: true), method: "POST", body: body)
        if http.statusCode == 401 {
            await onUnauthorized()
            throw APIError.unauthorized
        }
        if http.statusCode == 429 {
            throw APIError.rateLimited(retryAfter: http.value(forHTTPHeaderField: "Retry-After").flatMap { Int($0) })
        }
        if (200..<300).contains(http.statusCode) {
            return .saved(try DocumentDecoder.decode(PanelHoldSaved.self, from: data))
        }
        if let stopped = try? DocumentDecoder.decode(PanelHoldStopped.self, from: data) {
            return .stopped(stopped)
        }
        if let message = RefusalMessage.read(from: data) {
            throw APIError.rejected(message: message)
        }
        throw APIError.status(http.statusCode)
    }
}
