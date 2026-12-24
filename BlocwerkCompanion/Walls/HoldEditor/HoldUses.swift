import Foundation

/// How many current boulders use each hold, as the wall was read. It says nothing about a hold that was not read with it.
struct HoldUses: Equatable, Sendable {
    private let counts: [UUID: Int]
    private let known: Set<UUID>

    init(counts: [UUID: Int], known: Set<UUID>) {
        self.counts = counts
        self.known = known
    }

    /// Nil without the boulders, and on several photos before the links are known: a number too low would mislead.
    init?(_ data: WallData, linkPairs: [[UUID]]?, photos: Int) {
        guard data.boulders != nil, let holds = data.holds, linkPairs != nil || photos <= 1 else {
            return nil
        }
        counts = WallUsageHeat.counts(data.visibleBoulders, holds: holds, pairs: linkPairs ?? [])
        known = Set(holds.holds.map(\.id))
    }

    func of(_ id: UUID) -> Int? {
        known.contains(id) ? counts[id] ?? 0 : nil
    }
}
