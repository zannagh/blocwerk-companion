import Foundation

/// How many boulders use each hold, as the wall was read: the web editor's count. Every boulder that is not archived,
/// drafts and historic ones too, once per hold, without the kickboard rule; holds linked across photos are one. It says
/// nothing about a hold that was not read with it.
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
        counts = Self.count(data.visibleBoulders, pairs: linkPairs ?? [])
        known = Set(holds.holds.map(\.id))
    }

    /// The most boulders any hold of the wall is part of.
    var most: Int {
        counts.values.max() ?? 0
    }

    func of(_ id: UUID) -> Int? {
        known.contains(id) ? counts[id] ?? 0 : nil
    }

    private static func count(_ boulders: [BouldersDocumentBoulder], pairs: [[UUID]]) -> [UUID: Int] {
        let twins = HoldTwins(pairs: pairs)
        var counts: [UUID: Int] = [:]
        for boulder in boulders where !boulder.isArchived {
            for hold in Set(boulder.holds.flatMap { twins.group(of: $0.holdId) }) {
                counts[hold, default: 0] += 1
            }
        }
        return counts
    }
}

extension EditedHold {
    /// Nil where it is not known. A hold added here and not saved is used by none.
    func uses(in uses: HoldUses?) -> Int? {
        isNew ? 0 : uses?.of(id)
    }
}
