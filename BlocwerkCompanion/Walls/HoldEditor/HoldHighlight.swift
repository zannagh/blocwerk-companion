import Foundation

/// The highlight "Changes": which holds stay bright, and the walk through them. The rules are the web editor's.
struct HoldHighlight: Equatable, Sendable {
    /// The walk goes along rows of this height (a share of the photo's), there and back.
    private static let row = 0.11

    private(set) var isOn = false
    /// The one kind asked for, or nil for all.
    private(set) var only: PanelHoldChange.Kind?
    /// The hold the walk is at.
    private(set) var current: UUID?
    /// Its place in the walk. Kept when the hold is settled, so that the walk goes on from there.
    private var place: Int?

    /// The same highlight on another photo: the walk starts anew.
    var onAnotherPhoto: HoldHighlight {
        var next = self
        next.current = nil
        next.place = nil
        return next
    }

    mutating func start() {
        self = HoldHighlight()
        isOn = true
    }

    mutating func stop() {
        self = HoldHighlight()
    }

    /// Only this kind, or all again.
    mutating func choose(_ kind: PanelHoldChange.Kind) {
        let next = only == kind ? nil : kind
        start()
        only = next
    }

    /// The bright holds in the order of the walk. A kind whose last hold is settled gives way to all.
    func lit(_ holds: [EditedHold]) -> [EditedHold] {
        guard isOn else {
            return []
        }
        let changed = holds.filter { $0.change?.kind != nil }
        let asked = changed.filter { $0.change?.kind == only }
        return (asked.isEmpty ? changed : asked).sorted(by: Self.comesBefore)
    }

    /// The next hold of the walk (1) or the one before (-1); nil when nothing is bright.
    mutating func step(_ way: Int, in holds: [EditedHold]) -> UUID? {
        let walk = lit(holds)
        guard !walk.isEmpty else {
            return nil
        }
        let next = if let index = walk.firstIndex(where: { $0.id == current }) {
            index + way
        } else if let place {
            // The hold was settled and is gone from the walk: the one after it has its place now.
            way > 0 ? place : place - 1
        } else {
            way > 0 ? 0 : -1
        }
        let index = (next % walk.count + walk.count) % walk.count
        place = index
        current = walk[index].id
        return current
    }

    /// The reader picked a bright hold: the walk goes on from there.
    mutating func arrive(at id: UUID, in holds: [EditedHold]) {
        if let index = lit(holds).firstIndex(where: { $0.id == id }) {
            place = index
            current = id
        }
    }

    private static func comesBefore(_ a: EditedHold, _ b: EditedHold) -> Bool {
        let rowA = Int(a.y / row)
        let rowB = Int(b.y / row)
        guard rowA == rowB else {
            return rowA < rowB
        }
        return rowA.isMultiple(of: 2) ? a.x < b.x : a.x > b.x
    }
}
