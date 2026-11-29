import Foundation

/// How many boulders use each hold, by the web's rule (`WallUsageHeat.CountByHold`): every current boulder (not
/// archived, a draft or historic) counts once per hold it uses, and once per kickboard hold when its kickboard rule is
/// on. Holds nobody uses are absent. The web also counts a hold's linked twin on another panel; the app does not know
/// the links yet (the holds document carries none).
enum WallUsageHeat {
    static func counts(_ boulders: [BouldersDocumentBoulder], holds: HoldsDocument?) -> [UUID: Int] {
        let kickboard = Set((holds?.holds ?? []).filter { $0.onKickboard && !$0.kept }.map(\.id))
        var counts: [UUID: Int] = [:]
        for boulder in boulders where !boulder.isArchived && !boulder.isDraft && !boulder.isHistoric {
            var used = Set(boulder.holds.map(\.holdId))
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
