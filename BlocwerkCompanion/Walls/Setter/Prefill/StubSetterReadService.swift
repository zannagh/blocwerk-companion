import Foundation

/// The reads for fixtures and debug builds, from the wall's own documents: the boulder's holds still on the wall
/// (the first one only a guess, so the hint shows) and the ones gone counted as unmapped; no `boulder-meta`.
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

    /// The fixtures carry no people: answered as an instance without the route, so the meta filters stay hidden;
    /// with `-bwMetaSample YES` the first boulder needs review, the second is the reader's, with a beta video, and the
    /// fourth may not be edited by the reader; `-bwMovedHolds 0` says how many holds of the first one moved.
    func meta(_ wallId: UUID) async throws -> [BoulderMeta] {
        guard DebugLaunch.metaSample else {
            throw APIError.status(404)
        }
        let boulders = try await source.wall(wallId).visibleBoulders
        let signedOff = await StubSignedOffBoulders.shared.ids
        return boulders.enumerated().map { index, boulder in
            BoulderMeta(
                boulderId: boulder.id, createdByUserId: index == 1 ? DebugLaunch.metaSampleReader : nil, setterIds: [],
                hasBetaVideo: index == 1, needsReview: index == 0 && !signedOff.contains(boulder.id), canEdit: index != 3,
                movedHolds: index == 0 ? DebugLaunch.movedHolds : nil,
                canArchive: index == 0 && (DebugLaunch.movedHolds ?? 0) > 0)
        }
    }
}
