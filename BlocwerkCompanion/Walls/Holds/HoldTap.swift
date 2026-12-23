import CoreGraphics
import Foundation

/// Which hold of a photo lies under a tap, and what sits on what: the web's rules (`hold-tap-hit.js`).
///
/// Holds that sit on a hold are in front of it: a finger meets the front-most one first. Two holds that merely
/// overlap have no order, so the smaller one wins. A hold the last update did not find cannot be tapped.
struct HoldTap {
    /// A tap this close to a hold still picks it, in points on the screen.
    static let near: CGFloat = 10

    let holds: [HoldsDocumentHold]
    private let bases: [UUID: UUID]
    private let shown: [UUID: HoldsDocumentHold]

    init(_ all: [HoldsDocumentHold]) {
        holds = all.filter { !$0.kept }
        shown = Dictionary(holds.map { ($0.id, $0) }) { first, _ in first }
        bases = Dictionary(all.compactMap { hold in hold.stackedOn.map { (hold.id, $0) } }) { first, _ in first }
    }

    /// The hold at a point of the photo (0...1 on both axes) laid out at `size`: of those containing it the front-most,
    /// else the nearest within `near`; nil on empty wall.
    func hold(at point: CGPoint, size: CGSize) -> HoldsDocumentHold? {
        guard size.width > 0, size.height > 0 else {
            return nil
        }
        var hits: [HoldsDocumentHold] = []
        var nearest: HoldsDocumentHold?
        var nearestDistance = Self.near
        for hold in holds {
            let reach = hold.box.insetBy(dx: -Self.near / size.width, dy: -Self.near / size.height)
            guard reach.contains(point) else {
                continue
            }
            if hold.covers(point) {
                hits.append(hold)
                continue
            }
            let distance = hold.distance(to: point, size: size)
            if distance <= nearestDistance {
                nearest = hold
                nearestDistance = distance
            }
        }
        return front(of: hits) ?? nearest
    }

    /// The holds a hold sits on, nearest first; one that cannot be tapped is skipped. A loop in the data ends the walk.
    func below(_ hold: HoldsDocumentHold) -> [HoldsDocumentHold] {
        var seen: Set<UUID> = [hold.id]
        var chain: [HoldsDocumentHold] = []
        var next = bases[hold.id]
        while let id = next, seen.insert(id).inserted {
            if let base = shown[id] {
                chain.append(base)
            }
            next = bases[id]
        }
        return chain
    }

    /// Everything that sits on a hold, at any depth.
    func above(_ hold: HoldsDocumentHold) -> [HoldsDocumentHold] {
        holds.filter { other in other.id != hold.id && below(other).contains { $0.id == hold.id } }
    }

    /// The holds that lie substantially over or under a hold without being stacked with it.
    func overlapping(_ hold: HoldsDocumentHold) -> [HoldsDocumentHold] {
        let stack = Set((below(hold) + above(hold)).map(\.id))
        return holds.filter { $0.id != hold.id && !stack.contains($0.id) && HoldOverlap.isSubstantial(hold, $0) }
    }

    /// Of the holds under the point, what sits on the smallest one, as far up as was hit.
    private func front(of hits: [HoldsDocumentHold]) -> HoldsDocumentHold? {
        guard let smallest = hits.min(by: { $0.box.width * $0.box.height < $1.box.width * $1.box.height }) else {
            return nil
        }
        var top = smallest
        var height = 0
        for hit in hits {
            if let at = below(hit).firstIndex(where: { $0.id == smallest.id }), at >= height {
                top = hit
                height = at + 1
            }
        }
        return top
    }
}
