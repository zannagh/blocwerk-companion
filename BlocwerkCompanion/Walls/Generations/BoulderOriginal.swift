import Foundation

/// A boulder's older state, ready to draw: the panels of that generation with the boulder's holds of that time, as
/// the web's "Then" view and "Hold to see original" show it.
struct BoulderOriginal: Hashable, Sendable {
    let generation: Int
    let grid: WallPanelGrid
    let roles: [UUID: HoldRole]
    /// The panels carrying its holds.
    let panels: Set<UUID>
    /// The photo carrying most of its holds.
    let start: WallPanel?
    /// How many of the boulder's holds have no hold of that generation, so they are not drawn.
    let missing: Int

    /// Nil when there is nothing to show: no older state, or none of its holds lands on a photo of that generation.
    init?(then: BoulderThen, panels: [WallDocumentPanel]) {
        guard let generation = then.generation, !then.holds.isEmpty else {
            return nil
        }
        let grid = WallPanelGrid(panels: panels, holds: then.holds)
        let said = Dictionary(then.boulderHolds.map { ($0.holdId, HoldRole($0)) }, uniquingKeysWith: { first, _ in first })
        var roles: [UUID: HoldRole] = [:]
        for hold in then.holds {
            roles[hold.id] = said[hold.id] ?? HoldRole(kind: .normal, usage: .handAndFoot)
        }
        let carrying = grid.panels(of: Set(roles.keys))
        guard !carrying.isEmpty else {
            return nil
        }
        self.generation = generation
        self.grid = grid
        self.roles = roles
        self.panels = carrying
        start = grid.start(for: Set(roles.keys))
        missing = max(then.missingHolds, 0)
    }
}
