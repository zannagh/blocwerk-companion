import Foundation

/// Whether a remembered scan-first wall is still worth offering: it is still among the reader's walls, the reader is
/// still its admin, and it still has no 3D model. It asks what the app already reads: the reader's wall list with the
/// roles (`/api/v1/me/walls`) and the wall's 3D status. A question that gets no answer (offline, an older instance)
/// never makes a wall stale.
struct ScanFirstCheck: Sendable {
    /// The reader's walls, fresh from the instance; nil when it did not answer.
    var walls: @Sendable () async -> [MeWall]?
    /// The wall's 3D status; nil when the instance did not answer.
    var status: @Sendable (UUID) async -> View3DStatus?

    /// Asks nothing, so nothing is stale: the fixtures and tests that do not check.
    static let none = ScanFirstCheck(walls: { nil }, status: { _ in nil })

    /// The instance behind `source`; `.none` for a source without one.
    @MainActor
    static func live(_ source: (any WallDataSource)?) -> ScanFirstCheck {
        guard let source, let http = source.instanceSource else {
            return .none
        }
        let client = http.client
        let view3D = View3DServices.service(for: source)
        return ScanFirstCheck(
            // Not the saved list: one saved before the wall was made would not have it.
            walls: { try? await client.getDocument(WallPaths.meWalls, as: [MeWall].self) },
            status: { try? await view3D.status($0) })
    }

    /// The first of `entries` still waiting; the stale ones before it are forgotten without a word.
    @MainActor
    func firstWaiting(_ entries: [ScanFirstPending], in memory: ScanFirstMemory) async -> ScanFirstPending? {
        guard !entries.isEmpty else {
            return nil
        }
        let walls = await walls()
        for entry in entries {
            if await isStale(entry.wallId, walls: walls) {
                memory.clear(entry.wallId)
            } else {
                return entry
            }
        }
        return nil
    }

    private func isStale(_ wallId: UUID, walls: [MeWall]?) async -> Bool {
        if let walls {
            // Deleted, left, or no longer the reader's to manage.
            guard let wall = walls.first(where: { $0.id == wallId }) else {
                return true
            }
            if let role = wall.role, role != "Admin" {
                return true
            }
        }
        switch await status(wallId) {
        case .ok?, .invalidGeometry?:
            // It has a 3D model now: its scans are processed from its 3D scans like any other wall's.
            return true
        default:
            return false
        }
    }
}
