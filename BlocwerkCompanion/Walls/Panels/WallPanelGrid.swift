import Foundation

/// A wall's photos as the web app steps through them: one live panel at a time on its grid, each with its holds in
/// its own image space (the offline client's `WallPanelGrid`). A wall without panels shows its single photo. A
/// boulder's holds of no panel (virtual or legacy) are drawn on the centre panel.
struct WallPanelGrid: Hashable, Sendable {
    let panels: [WallPanel]
    private let holds: [HoldsDocumentHold]

    init(wall: WallDocument, holds: HoldsDocument?) {
        self.holds = holds?.holds ?? []
        if !wall.panels.isEmpty {
            panels = wall.panels
                .sorted { ($0.row, $0.col) < ($1.row, $1.col) }
                .map { WallPanel(id: $0.id, col: $0.col, row: $0.row, sha: $0.sha, isOutdated: $0.generation < wall.generation) }
        } else if let sha = wall.photoSha {
            panels = [WallPanel(id: nil, col: 0, row: 0, sha: sha, isOutdated: false)]
        } else {
            panels = []
        }
    }

    /// The wall as it was at an earlier generation: that generation's panels with the holds of that time. None is
    /// marked outdated: there every photo is older than today's wall on purpose.
    init(panels: [WallDocumentPanel], holds: [HoldsDocumentHold]) {
        self.holds = holds
        self.panels = panels
            .sorted { ($0.row, $0.col) < ($1.row, $1.col) }
            .map { WallPanel(id: $0.id, col: $0.col, row: $0.row, sha: $0.sha, isOutdated: false) }
    }

    /// The origin cell, else the first photo.
    var first: WallPanel? {
        panels.first { $0.col == 0 && $0.row == 0 } ?? panels.first
    }

    /// The live centre panel, where a boulder's holds of no panel are drawn.
    var centre: WallPanel? {
        panels.first { $0.id != nil && $0.col == 0 && $0.row == 0 }
    }

    /// The photo carrying most of a boulder's holds; the first one when none carries any.
    func start(for holdIds: Set<UUID>) -> WallPanel? {
        let counted = panels.map { ($0, boulderHolds(on: $0, holdIds: holdIds).count) }.filter { $0.1 > 0 }
        let best = counted.min { lhs, rhs in
            (-lhs.1, lhs.0.row, lhs.0.col) < (-rhs.1, rhs.0.row, rhs.0.col)
        }
        return best?.0 ?? first
    }

    /// The panels a boulder's holds are drawn on.
    func panels(of holdIds: Set<UUID>) -> Set<UUID> {
        Set(panels.filter { !boulderHolds(on: $0, holdIds: holdIds).isEmpty }.compactMap(\.id))
    }

    /// The panel a hold is drawn on (the centre panel for a hold of no panel).
    func panel(of holdId: UUID) -> WallPanel? {
        panels.first { !boulderHolds(on: $0, holdIds: [holdId]).isEmpty }
    }

    /// The holds the wall view draws on a panel, bases before what is stacked on them.
    func holds(on panel: WallPanel) -> [HoldsDocumentHold] {
        Self.ordered(holds.filter { $0.panelId == panel.id })
    }

    /// A boulder's holds drawn on a panel: that panel's, and on the centre panel also those of no panel.
    func boulderHolds(on panel: WallPanel, holdIds: Set<UUID>) -> [HoldsDocumentHold] {
        let isCentre = panel.id != nil && centre?.id == panel.id
        return Self.ordered(holds.filter {
            holdIds.contains($0.id) && ($0.panelId == panel.id || (isCentre && $0.panelId == nil))
        })
    }

    /// The holds a setter can pick on a panel: that panel's (not the ones kept unconfirmed from an earlier
    /// generation, unless the boulder uses them) and, on the centre panel, those of no panel. They come as they lie on
    /// each other, as in the web's picker: the last is drawn over the others and met first by a tap.
    func pickable(on panel: WallPanel, keeping used: Set<UUID> = []) -> [HoldsDocumentHold] {
        let isCentre = panel.id != nil && centre?.id == panel.id
        let onPanel = holds.filter { $0.panelId == panel.id || (isCentre && $0.panelId == nil) }
        // Ordered with the hidden ones, as on the web: one of them may hold a stack together.
        return HoldPile.backToFront(onPanel, id: \.id, base: \.stackedOn) { $0.box.width * $0.box.height }
            .filter { !$0.kept || used.contains($0.id) }
    }

    /// The photo next to `panel` on the grid, or nil.
    func neighbour(of panel: WallPanel, dCol: Int, dRow: Int) -> WallPanel? {
        guard panel.id != nil else {
            return nil
        }
        return panels.first { $0.col == panel.col + dCol && $0.row == panel.row + dRow }
    }

    private static func ordered(_ holds: [HoldsDocumentHold]) -> [HoldsDocumentHold] {
        holds.filter { $0.stackedOn == nil } + holds.filter { $0.stackedOn != nil }
    }
}
