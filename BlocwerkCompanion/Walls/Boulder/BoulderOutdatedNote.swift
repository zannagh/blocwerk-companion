import SwiftUI

/// The web's note above a boulder's photos when a panel carrying its holds lags the wall's generation (waits for the
/// rest of an update). Only walls of several panels have it, as on the web.
struct BoulderOutdatedNote: View {
    let grid: WallPanelGrid
    /// The panels carrying the boulder's holds.
    let panels: Set<UUID>

    var body: some View {
        if Self.shows(grid: grid, panels: panels) {
            BWNotice(text: "Some of this boulder's holds are on a panel awaiting update.")
        }
    }

    nonisolated static func shows(grid: WallPanelGrid, panels: Set<UUID>) -> Bool {
        grid.panels.count > 1 && grid.panels.contains { panel in
            panel.isOutdated && panel.id.map(panels.contains) == true
        }
    }
}
