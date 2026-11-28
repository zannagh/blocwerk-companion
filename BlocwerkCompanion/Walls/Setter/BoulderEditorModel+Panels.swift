import Foundation

/// The picker's panels, as the web revise's `RevisePanelTracker`: where the picks are, and the first panel with
/// picks that was never on screen (a revise saves only once it was looked at).
extension BoulderEditorModel {
    /// The first panel, in grid order, holding picks that were never shown, and how many.
    var unseenPicks: (panel: WallPanel, count: Int)? {
        guard let grid else {
            return nil
        }
        for panel in grid.panels where !seenPanels.contains(panel) {
            let count = picks.keys.count { grid.panel(of: $0) == panel }
            if count > 0 {
                return (panel, count)
            }
        }
        return nil
    }

    /// Picks on panels other than the one shown.
    var picksOnOtherPanels: Int {
        guard let grid, let shownPanel, grid.panels.count > 1 else {
            return 0
        }
        return picks.keys.count { grid.panel(of: $0).map { $0 != shownPanel } ?? false }
    }

    /// "Panel 2/4", as the web labels them.
    func label(of panel: WallPanel) -> String {
        let panels = grid?.panels ?? []
        return "Panel \((panels.firstIndex(of: panel) ?? 0) + 1)/\(panels.count)"
    }
}
