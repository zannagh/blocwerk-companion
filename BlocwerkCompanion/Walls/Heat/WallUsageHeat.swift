import Foundation

/// How many boulders use each hold, by the web's rule (`WallUsageHeat.CountByHold`): every current boulder (not
/// archived, a draft or historic) counts once per hold it uses, and once per kickboard hold when its kickboard rule is
/// on. Holds nobody uses are absent. Holds linked across panels are one physical hold, as the web's
/// `BoulderHoldReconciler` makes them: a boulder using either lights up both, counted once.
enum WallUsageHeat {
    static func counts(_ boulders: [BouldersDocumentBoulder], holds: HoldsDocument?, pairs: [[UUID]] = []) -> [UUID: Int] {
        let twins = HoldTwins(pairs: pairs)
        let kickboard = Set((holds?.holds ?? []).filter { $0.onKickboard && !$0.kept }.map(\.id))
        var counts: [UUID: Int] = [:]
        for boulder in boulders where !boulder.isArchived && !boulder.isDraft && !boulder.isHistoric {
            var used = Set(boulder.holds.flatMap { twins.group(of: $0.holdId) })
            if boulder.kickboardFootholdsOn {
                used.formUnion(kickboard)
            }
            for hold in used {
                counts[hold, default: 0] += 1
            }
        }
        return counts
    }
}
