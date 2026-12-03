import Foundation

/// A place on a wall's panel grid: (0, 0) is the centre, columns grow to the right and rows downwards.
struct PanelCell: Codable, Hashable, Sendable, Comparable, Identifiable {
    let col: Int
    let row: Int

    static let centre = PanelCell(col: 0, row: 0)

    var id: Self { self }

    /// The place one step closer to the centre, which the server updates together with this one; nil for the centre.
    var towardCentre: PanelCell? {
        if col != 0 {
            return PanelCell(col: col - col.signum(), row: row)
        }
        return row == 0 ? nil : PanelCell(col: col, row: row - row.signum())
    }

    var neighbours: [PanelCell] {
        [PanelCell(col: col - 1, row: row), PanelCell(col: col + 1, row: row),
         PanelCell(col: col, row: row - 1), PanelCell(col: col, row: row + 1)]
    }

    /// Centre first, then outward, as the server goes through the panels.
    static func < (lhs: PanelCell, rhs: PanelCell) -> Bool {
        (abs(lhs.col) + abs(lhs.row), lhs.row, lhs.col) < (abs(rhs.col) + abs(rhs.row), rhs.row, rhs.col)
    }

    /// "Centre panel", "Left panel", "Panel above", "Panel 2 to the right", … (the server's `PanelPositionName`).
    var name: String {
        let side = col > 0 ? "right" : "left"
        let level = row < 0 ? "above" : "below"
        let across = abs(col)
        let down = abs(row)
        if across == 0, down == 0 {
            return "Centre panel"
        }
        if down == 0 {
            return across == 1 ? "\(side.capitalized) panel" : "Panel \(across) to the \(side)"
        }
        if across == 0 {
            return down == 1 ? "Panel \(level)" : "Panel \(down) \(level)"
        }
        return across == 1 && down == 1 ? "Panel \(level) \(side)" : "Panel \(down) \(level), \(across) \(side)"
    }

    /// The name inside a sentence: "centre panel", "panel above".
    var nameInSentence: String {
        name.prefix(1).lowercased() + name.dropFirst()
    }
}
