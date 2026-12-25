import CoreGraphics
import Foundation

/// The instance's rule for a spot of a photo (`LookOverRules.HoldAtSpot`), so that nothing is offered that it refuses:
/// a hold the update found whose outline (or circle) contains the spot or passes within 3 pixels of the photo means that
/// hold; else the spot is bare wall.
enum LookOverSpot {
    static let snap: CGFloat = 3

    /// `point` is in shares of the photo. Without the photo's size only a spot inside a hold counts, on a unit square.
    static func tap(
        at point: CGPoint, holds: [LookOverPanelHold], asked: UUID, size: CGSize?, canReassign: Bool
    ) -> LookOverTap {
        guard (0...1).contains(point.x), (0...1).contains(point.y) else {
            return .outside
        }
        let known = size.flatMap { $0.width > 0 && $0.height > 0 ? $0 : nil }
        let space = known ?? CGSize(width: 1, height: 1)
        let spot = CGPoint(x: point.x * space.width, y: point.y * space.height)
        let near = holds.filter { !$0.kept && $0.id != asked }
            .map { (hold: $0, gap: gap(from: spot, to: $0, in: space)) }
            .filter { $0.gap <= (known == nil ? 0 : snap) }
        guard let nearest = near.min(by: { $0.gap < $1.gap }) else {
            return .spot
        }
        guard canReassign else {
            return .blocked
        }
        let containing = Set(near.filter { $0.gap == 0 }.map(\.hold.id))
        return .hold(front(of: containing, among: holds) ?? nearest.hold.id)
    }

    /// How far outside the hold a point lies: 0 inside it.
    private static func gap(from point: CGPoint, to hold: LookOverPanelHold, in size: CGSize) -> CGFloat {
        let path = hold.path(in: size)
        if path.contains(point, eoFill: true) {
            return 0
        }
        guard let shape = hold.shapePoints, shape.count >= 3 else {
            let centre = CGPoint(x: hold.x * size.width, y: hold.y * size.height)
            return max(OutlineGeometry.distance(point, centre) - hold.radius * max(size.width, size.height), 0)
        }
        let corners = shape.map { CGPoint(x: (hold.x + $0.dx) * size.width, y: (hold.y + $0.dy) * size.height) }
        return corners.indices.map { OutlineGeometry.distance(point, toSegment: corners[$0], corners[($0 + 1) % corners.count]) }
            .min() ?? .infinity
    }

    /// The one lying on top of the others, by the hold editor's order: smaller in front, a hold over what it sits on.
    private static func front(of ids: Set<UUID>, among holds: [LookOverPanelHold]) -> UUID? {
        let edited = holds.map { hold in
            var edited = EditedHold(clientId: hold.id, x: hold.x, y: hold.y, radius: hold.radius)
            edited.outline = HoldShape(read: hold.shapePoints, control: nil)
            edited.base = HoldBase(read: hold.stackedOn)
            return edited
        }
        return HoldPile.backToFront(edited).last { ids.contains($0.id) }?.id
    }
}
