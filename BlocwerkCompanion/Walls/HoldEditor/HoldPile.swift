import CoreGraphics
import Foundation

/// Holds that sit on holds, by the web's rules (`HoldStackOrder`). A base that is not on the photo counts as none, and a
/// loop in the data ends the walk.
struct HoldPile {
    private let ids: Set<UUID>
    private let bases: [UUID: UUID]

    init(_ holds: [EditedHold]) {
        ids = Set(holds.map(\.id))
        bases = Dictionary(holds.compactMap { hold in hold.base.holdId.map { (hold.id, $0) } }) { first, _ in first }
    }

    /// The holds a hold sits on, nearest first.
    func below(_ id: UUID) -> [UUID] {
        var seen: Set<UUID> = [id]
        var chain: [UUID] = []
        var next = bases[id]
        while let base = next, ids.contains(base), seen.insert(base).inserted {
            chain.append(base)
            next = bases[base]
        }
        return chain
    }

    /// Everything that sits on a hold, at any depth.
    func above(_ id: UUID) -> [UUID] {
        bases.keys.filter { $0 != id && below($0).contains(id) }
    }

    /// Whether the upper hold cannot be put on the lower one: they are the same, or the lower one already sits on it.
    func wouldLoop(_ upper: UUID, on lower: UUID) -> Bool {
        upper == lower || below(lower).contains(upper)
    }

    /// The holds as they lie on each other, the front one last: larger ones first, so that a small hold is never out of
    /// reach under a large one, but a base before what sits on it. Two of one size go by id.
    static func backToFront(_ holds: [EditedHold]) -> [EditedHold] {
        let sized = holds.map { hold in
            let box = HoldOutline.box(hold)
            return (hold: hold, area: box.width * box.height)
        }
        let bySize = sized.sorted {
            $0.area == $1.area ? $0.hold.id.uuidString < $1.hold.id.uuidString : $0.area > $1.area
        }.map(\.hold)
        let pile = HoldPile(holds)
        guard !pile.bases.isEmpty else {
            return bySize
        }
        let byId = Dictionary(bySize.map { ($0.id, $0) }) { first, _ in first }
        var placed: Set<UUID> = []
        return bySize.flatMap { hold in
            (pile.below(hold.id).reversed() + [hold.id]).filter { placed.insert($0).inserted }.compactMap { byId[$0] }
        }
    }

    /// The updates in an order the instance takes one by one: each hold after what it sits on now, so that a pile turned
    /// around never closes a loop halfway.
    static func basesFirst(_ updates: [PanelHoldUpdate], among holds: [EditedHold]) -> [PanelHoldUpdate] {
        guard updates.contains(where: { $0.base != nil }) else {
            return updates
        }
        let pile = HoldPile(holds)
        return updates.enumerated()
            .map { (update: $0.element, depth: pile.below($0.element.id).count, place: $0.offset) }
            .sorted { ($0.depth, $0.place) < ($1.depth, $1.place) }
            .map(\.update)
    }

    /// The holds without the bases that were chosen here and are gone on the instance: such a hold sits on what it sat on
    /// before, a new one on what the instance finds.
    static func withoutGoneBases(_ holds: [EditedHold], read: [UUID: EditedHold]) -> [EditedHold] {
        let ids = Set(holds.map(\.id))
        return holds.map { hold in
            let before = hold.isNew ? .undecided : read[hold.id]?.base ?? .wall
            guard let base = hold.base.holdId, !ids.contains(base), hold.base != before else {
                return hold
            }
            var free = hold
            free.base = before
            return free
        }
    }
}
