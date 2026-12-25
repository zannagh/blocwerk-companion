import CoreGraphics
import Foundation

/// What the look-over reads to draw a panel's photo: its holds and the photo's size in pixels.
extension APIClient {
    func lookOverHolds(_ wallId: UUID, panelId: UUID) async throws -> [LookOverPanelHold] {
        try await getDocument(Self.lookOverPath(wallId, "holds?panelId=\(WallPaths.id(panelId))"))
    }

    func lookOverPanelSize(_ wallId: UUID, panelId: UUID) async throws -> CGSize {
        let size: LookOverPanelSize = try await getDocument(Self.lookOverPath(wallId, "panel-size?panelId=\(WallPaths.id(panelId))"))
        return CGSize(width: size.width, height: size.height)
    }
}
