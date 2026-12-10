import Foundation

/// How the linking tool shows the link state of the holds of two panel photos, as the web's tool does: not linked
/// (blue), linked (green, with a mark), or linked to more than one hold of the other photo (red, dashed). A hold is the
/// same as only one hold there, so a red one has a wrong link to break.
enum PanelLinkOverview {
    enum State: Equatable {
        case unlinked
        case linked
        case double
    }

    /// The mark of a linked hold whose links all go to photos other than the one shown next to it.
    static let linkedElsewhereMark = "↗"

    /// The holds of the two shown photos linked to more than one hold of the other one.
    static func doubles(left: [UUID], right: [UUID], links: [HoldLinkPair]) -> Set<UUID> {
        let leftIds = Set(left)
        let rightIds = Set(right)
        var result = Set<UUID>()
        for hold in leftIds.union(rightIds) {
            let other = leftIds.contains(hold) ? rightIds : leftIds
            let partners = Set(links.compactMap { $0.partner(of: hold) }.filter(other.contains))
            if partners.count > 1 {
                result.insert(hold)
            }
        }
        return result
    }

    static func state(_ hold: UUID, links: [HoldLinkPair], doubles: Set<UUID>) -> State {
        if doubles.contains(hold) {
            return .double
        }
        return links.contains { $0.involves(hold) } ? .linked : .unlinked
    }

    /// How many holds of the other shown photo the hold is linked to, or the "elsewhere" mark when its links go to other
    /// photos only; nil for a hold without links.
    static func mark(_ hold: UUID, other: Set<UUID>, links: [HoldLinkPair]) -> String? {
        let partners = links.compactMap { $0.partner(of: hold) }
        guard !partners.isEmpty else {
            return nil
        }
        let shown = partners.filter(other.contains).count
        return shown > 0 ? String(shown) : linkedElsewhereMark
    }

    /// The wall's links with one hold on each shown photo, in the wall's order: the list the tool numbers.
    static func between(left: [UUID], right: [UUID], links: [HoldLinkPair]) -> [HoldLinkPair] {
        let leftIds = Set(left)
        let rightIds = Set(right)
        return links.filter {
            (leftIds.contains($0.a) && rightIds.contains($0.b)) || (leftIds.contains($0.b) && rightIds.contains($0.a))
        }
    }

    /// The pair the tool opens on: the first panel and one next to it (same row or column), else the first two.
    static func initialPair(_ panels: [WallPanel]) -> (left: WallPanel, right: WallPanel)? {
        guard panels.count >= 2, let first = panels.first else {
            return nil
        }
        let next = panels.dropFirst().first { isAdjacent(first, $0) } ?? panels[1]
        return (first, next)
    }

    static func isAdjacent(_ a: WallPanel, _ b: WallPanel) -> Bool {
        (abs(a.col - b.col) == 1 && a.row == b.row) || (abs(a.row - b.row) == 1 && a.col == b.col)
    }
}
