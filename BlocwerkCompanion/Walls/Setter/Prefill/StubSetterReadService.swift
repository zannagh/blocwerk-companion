import Foundation

/// The reads for fixtures and debug builds, from the wall's own documents: the boulder's holds still on the wall
/// (the first one only a guess, so the hint shows), the ones gone counted as unmapped, and no setters.
struct StubSetterReadService: SetterReadService {
    let source: any WallDataSource

    func prefill(_ wallId: UUID, boulderId: UUID) async throws -> RevisePrefill {
        let wall = try await source.wall(wallId)
        let onWall = Set(wall.holds?.holds.map(\.id) ?? [])
        let boulder = wall.visibleBoulders.first { $0.id == boulderId }
        let kept = (boulder?.holds ?? []).filter { onWall.contains($0.holdId) }
        let holds = kept.enumerated().map { index, hold in
            RevisePrefillHold(holdId: hold.holdId, type: hold.type, usage: hold.usage, guessed: index == 0)
        }
        return RevisePrefill(
            holds: holds, unmappedCount: (boulder?.holds.count ?? 0) - kept.count, splitCount: 0, startPanelId: nil)
    }

    func meta(_ wallId: UUID) async throws -> [BoulderMeta] {
        []
    }
}
