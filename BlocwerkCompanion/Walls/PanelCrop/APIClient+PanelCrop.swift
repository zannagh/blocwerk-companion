import Foundation

/// The panel photo crop (`/api/v1/walls/{w}/panels/{p}/crop`), wall admins only. A refusal keeps the instance's words.
extension APIClient {
    static func cropPath(_ wallId: UUID, panelId: UUID, preview: Bool = false) -> String {
        "/api/v1/walls/\(WallPaths.id(wallId))/panels/\(WallPaths.id(panelId))/crop" + (preview ? "/preview" : "")
    }

    func cropState(_ wallId: UUID, panelId: UUID) async throws -> PanelCropState {
        try await worded("GET", Self.cropPath(wallId, panelId: panelId))
    }

    func previewCrop(_ wallId: UUID, panelId: UUID, _ rect: PanelCropRect) async throws -> PanelCropPreview {
        try await worded("POST", Self.cropPath(wallId, panelId: panelId, preview: true), body: PanelCropRequest(rect))
    }

    /// Crops; without `confirmRemovals` a crop that cuts holds off writes nothing and answers `applied: false`.
    func crop(_ wallId: UUID, panelId: UUID, _ request: PanelCropRequest) async throws -> PanelCropResult {
        try await worded("PUT", Self.cropPath(wallId, panelId: panelId), body: request)
    }

    func undoCrop(_ wallId: UUID, panelId: UUID) async throws -> PanelCropResult {
        try await worded("DELETE", Self.cropPath(wallId, panelId: panelId))
    }
}
