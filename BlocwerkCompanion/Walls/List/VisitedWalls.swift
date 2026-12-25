import Foundation
import Observation

/// The visits of the pages on the Walls tab's stack: one per wall, kept while a page of it is there.
@MainActor
@Observable
final class VisitedWalls {
    /// Counts the visits ended: a page still showing one is drawn anew. The visits themselves begin while a page is drawn,
    /// so they are not observed.
    private(set) var ended = 0
    @ObservationIgnored private var open: [UUID: VisitedWall] = [:]
    @ObservationIgnored private let make: (UUID) -> VisitedWall

    init(make: @escaping (UUID) -> VisitedWall = { VisitedWall(wallId: $0) }) {
        self.make = make
    }

    /// The visit a page of this wall belongs to: the open one, so a page does not switch under the reader's finger,
    /// or a new one while the reader is known to only visit the wall.
    func visit(of wallId: UUID?, marked: Set<UUID>) -> VisitedWall? {
        guard let wallId else {
            return nil
        }
        if let visit = open[wallId] {
            return visit
        }
        guard marked.contains(wallId) else {
            return nil
        }
        let visit = make(wallId)
        open[wallId] = visit
        return visit
    }

    /// A page of this wall is on the stack as a visitor's: its cache goes with the visit.
    func isOpen(_ wallId: UUID) -> Bool {
        open[wallId] != nil
    }

    /// Ends the visits of walls with no page on the stack any more.
    func keep(_ routes: [WallRoute], sheet: UUID?) {
        let named = Set(routes.compactMap(\.namedWallId))
        for wallId in Array(open.keys) where !named.contains(wallId) {
            end(wallId, sheet: sheet)
        }
    }

    /// Ends a wall's visit. A wall still open in the sheet keeps its cache; the sheet forgets it when it closes.
    func end(_ wallId: UUID, sheet: UUID?) {
        guard let visit = open.removeValue(forKey: wallId) else {
            return
        }
        ended += 1
        if wallId != sheet {
            visit.forget()
        }
    }
}
