import Foundation

/// Holds linked across panels, grouped: each group is one physical hold seen on several photos. Pairs chain, so a
/// hold linked to two others makes a group of three.
struct HoldTwins {
    private var groupOf: [UUID: Set<UUID>] = [:]

    init(pairs: [[UUID]]) {
        for pair in pairs where pair.count >= 2 {
            var merged = Set(pair)
            for id in pair {
                merged.formUnion(groupOf[id] ?? [])
            }
            for id in merged {
                groupOf[id] = merged
            }
        }
    }

    /// The hold and every hold linked to it.
    func group(of hold: UUID) -> Set<UUID> {
        groupOf[hold] ?? [hold]
    }
}
