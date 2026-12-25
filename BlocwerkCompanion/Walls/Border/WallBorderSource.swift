import Foundation

/// Where the border page reads and saves: the instance, or memory under the fixtures.
struct WallBorderSource: Sendable {
    let read: @Sendable () async throws -> WallBorder
    let send: @Sendable ([DocumentPoint]) async throws -> WallBorder

    static func instance(_ client: APIClient, wallId: UUID) -> WallBorderSource {
        WallBorderSource(
            read: { try await client.wallBorder(wallId) },
            send: { try await client.saveWallBorder(wallId, points: $0) })
    }

    /// A drawn border on the fixtures' centre photo; a save is answered with what was sent and kept nowhere else.
    static func fixture(_ data: WallData) -> WallBorderSource {
        let grid = WallPanelGrid(wall: data.wall, holds: nil)
        let panelId = (grid.centre ?? grid.first)?.id
        return WallBorderSource(
            read: { WallBorder(panelId: panelId, points: WallBorderShape.start, canEdit: true) },
            send: { WallBorder(panelId: panelId, points: $0, canEdit: true) })
    }
}
