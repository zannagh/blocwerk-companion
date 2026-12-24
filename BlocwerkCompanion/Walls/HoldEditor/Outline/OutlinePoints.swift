import CoreGraphics
import Foundation

/// The points of a hold's outline as a finger works on them: the corners, or what a smooth outline goes through. A hold
/// without an outline starts from its circle (a foothold from its square), as it is drawn.
struct OutlinePoints: Equatable {
    /// Two handles closer than this on the screen could not be told apart by a finger.
    static let gap: CGFloat = 34

    let centre: CGPoint
    private(set) var points: [DocumentPoint]
    let isSmooth: Bool

    init(_ hold: EditedHold) {
        centre = CGPoint(x: hold.x, y: hold.y)
        isSmooth = hold.outline.isSmooth
        points = hold.outline.control ?? (hold.outline.hasOutline ? hold.shapePoints : nil) ?? Self.ring(hold)
    }

    var shape: HoldShape {
        isSmooth ? HoldShape(through: points) : HoldShape(corners: points)
    }

    /// Where a point lies on the photo, 0..1 per axis.
    func spot(_ index: Int) -> CGPoint {
        CGPoint(x: centre.x + points[index].dx, y: centre.y + points[index].dy)
    }

    /// The points that show a handle on a photo of this size: only as many as fit side by side, the picked one always.
    func handles(on photo: CGSize, picked: Int?) -> [Int] {
        let first = picked.flatMap { points.indices.contains($0) ? $0 : nil } ?? 0
        var shown: [Int] = []
        for step in points.indices {
            let index = (first + step) % points.count
            if let last = shown.last, distance(index, last, on: photo) < Self.gap || distance(index, first, on: photo) < Self.gap {
                continue
            }
            shown.append(index)
        }
        return shown.count > 2 ? shown.sorted() : Array(points.indices)
    }

    /// One point moved to a spot of the photo. The points without a handle on both sides of it go along, less the further
    /// away they are, so no unseen corner stays behind.
    func moving(_ index: Int, to spot: CGPoint, handles: [Int]) -> OutlinePoints {
        guard let place = handles.firstIndex(of: index) else {
            return self
        }
        let count = points.count, from = points[index]
        let target = DocumentPoint(dx: min(max(spot.x, 0), 1) - centre.x, dy: min(max(spot.y, 0), 1) - centre.y)
        var next = self
        next.points[index] = target
        let after = handles[(place + 1) % handles.count], before = handles[(place + handles.count - 1) % handles.count]
        for (direction, end) in [(1, after), (-1, before)] {
            let length = ((end - index) * direction + count) % count
            for step in 1..<max(length, 1) {
                let near = (index + direction * step + count) % count
                let share = 1 - Double(step) / Double(length)
                next.points[near] = DocumentPoint(
                    dx: points[near].dx + (target.dx - from.dx) * share, dy: points[near].dy + (target.dy - from.dy) * share)
            }
        }
        return next
    }

    /// Without this point and the unseen ones beside it, so that something is seen to happen; nil when three would not stay.
    func removing(_ index: Int, handles: [Int]) -> OutlinePoints? {
        guard let place = handles.firstIndex(of: index), handles.count > 3 else {
            return nil
        }
        let from = handles[(place + 1) % handles.count], to = handles[(place + handles.count - 1) % handles.count]
        let length = (to - from + points.count) % points.count
        var next = self
        next.points = (0...length).map { points[(from + $0) % points.count] }
        return next
    }

    /// A new point on the line next to a spot of the photo, if the line is within `reach` on the screen, and its index.
    func adding(near spot: CGPoint, on photo: CGSize, reach: CGFloat) -> (points: OutlinePoints, index: Int)? {
        let line = shape.points ?? []
        var best: (distance: CGFloat, edge: Int, at: DocumentPoint)?
        for edge in line.indices {
            let a = line[edge], b = line[(edge + 1) % line.count]
            let way = CGPoint(x: (b.dx - a.dx) * photo.width, y: (b.dy - a.dy) * photo.height)
            let finger = CGPoint(x: (spot.x - centre.x - a.dx) * photo.width, y: (spot.y - centre.y - a.dy) * photo.height)
            let square = way.x * way.x + way.y * way.y
            let along = square > 0 ? min(max((finger.x * way.x + finger.y * way.y) / square, 0), 1) : 0
            let distance = hypot(finger.x - along * way.x, finger.y - along * way.y)
            if distance <= reach, distance < best?.distance ?? .infinity {
                best = (distance, edge, DocumentPoint(dx: a.dx + (b.dx - a.dx) * along, dy: a.dy + (b.dy - a.dy) * along))
            }
        }
        guard let best else {
            return nil
        }
        // A curve has several pieces of line from one of its points to the next.
        let pieces = max(line.count / points.count, 1)
        let index = min(best.edge / pieces, points.count - 1) + 1
        var next = self
        next.points.insert(best.at, at: index)
        return (next, index)
    }

    private func distance(_ a: Int, _ b: Int, on photo: CGSize) -> CGFloat {
        hypot((points[a].dx - points[b].dx) * photo.width, (points[a].dy - points[b].dy) * photo.height)
    }

    private static func ring(_ hold: EditedHold) -> [DocumentPoint] {
        let radius = hold.radius
        if hold.isFoot {
            let square: [(Double, Double)] = [(-1, -1), (0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0)]
            return square.map { DocumentPoint(dx: $0.0 * radius, dy: $0.1 * radius) }
        }
        return (0..<20).map { step in
            let angle = Double(step) * .pi / 10
            return DocumentPoint(dx: cos(angle) * radius, dy: sin(angle) * radius)
        }
    }
}
