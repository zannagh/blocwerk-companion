import Foundation

/// A boulder's holds as its page draws and counts them (the offline client's `BoulderHolds`): each hold's role,
/// the panels that carry them, and how many the live holds document no longer has (a historic boulder's).
struct BoulderHolds: Hashable, Sendable {
    let roles: [UUID: HoldRole]
    /// Whether the wall's holds are available (else nothing is known of them).
    let isSaved: Bool
    let panels: Set<UUID>
    let missing: Int
    /// Whether a wall hold has the colour of the boulder's "feet of one colour" rule.
    let colourRuleMatches: Bool

    init(boulder: BouldersDocumentBoulder, holds: HoldsDocument?, grid: WallPanelGrid) {
        var roles: [UUID: HoldRole] = [:]
        for hold in boulder.holds where roles[hold.holdId] == nil {
            roles[hold.holdId] = HoldRole(hold)
        }
        self.roles = roles
        let ids = Set(roles.keys)
        isSaved = holds != nil
        panels = grid.panels(of: ids)
        missing = holds.map { document in ids.count - document.holds.count { ids.contains($0.id) } } ?? 0
        if let colour = boulder.footColorOnly, !colour.isEmpty, let holds {
            colourRuleMatches = holds.holds.contains { $0.color == colour }
        } else {
            colourRuleMatches = false
        }
    }

    var ids: Set<UUID> {
        Set(roles.keys)
    }
}
