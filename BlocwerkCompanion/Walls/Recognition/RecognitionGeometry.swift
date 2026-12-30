import CoreGraphics
import Foundation

/// The plane geometry the live view needs.
enum RecognitionGeometry {
    static func edges(_ polygon: [CGPoint]) -> [(CGPoint, CGPoint)] {
        polygon.indices.map { (polygon[$0], polygon[($0 + 1) % polygon.count]) }
    }

    /// How far from `centre` the outline reaches in the direction of the unit vector; 0 when it is not crossed.
    static func edge(of polygon: [CGPoint], from centre: CGPoint, along unit: CGVector) -> Double {
        var far = 0.0
        for (a, b) in edges(polygon) {
            let side = CGVector(dx: b.x - a.x, dy: b.y - a.y)
            let cross = unit.dx * side.dy - unit.dy * side.dx
            guard abs(cross) > 1e-9 else {
                continue
            }
            let way = CGVector(dx: a.x - centre.x, dy: a.y - centre.y)
            let distance = (way.dx * side.dy - way.dy * side.dx) / cross
            let share = (way.dx * unit.dy - way.dy * unit.dx) / cross
            if distance > far, share >= 0, share <= 1 {
                far = distance
            }
        }
        return far
    }

    static func contains(_ polygon: [CGPoint], _ point: CGPoint) -> Bool {
        var inside = false
        for (a, b) in edges(polygon) where (a.y > point.y) != (b.y > point.y) {
            if point.x < (b.x - a.x) * (point.y - a.y) / (b.y - a.y) + a.x {
                inside.toggle()
            }
        }
        return inside
    }

    /// The shortest way between two stretches of line.
    static func distance(_ first: (CGPoint, CGPoint), _ second: (CGPoint, CGPoint)) -> Double {
        if crosses(first, second) {
            return 0
        }
        return min(
            distance(first.0, to: second), distance(first.1, to: second),
            distance(second.0, to: first), distance(second.1, to: first))
    }

    static func distance(_ point: CGPoint, to line: (CGPoint, CGPoint)) -> Double {
        let side = CGVector(dx: line.1.x - line.0.x, dy: line.1.y - line.0.y)
        let length = side.dx * side.dx + side.dy * side.dy
        let way = (point.x - line.0.x) * side.dx + (point.y - line.0.y) * side.dy
        let share = length > 0 ? min(max(way / length, 0), 1) : 0
        return hypot(point.x - line.0.x - share * side.dx, point.y - line.0.y - share * side.dy)
    }

    private static func crosses(_ first: (CGPoint, CGPoint), _ second: (CGPoint, CGPoint)) -> Bool {
        let turn = { (a: CGPoint, b: CGPoint, c: CGPoint) in (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x) }
        return turn(first.0, first.1, second.0) * turn(first.0, first.1, second.1) < 0
            && turn(second.0, second.1, first.0) * turn(second.0, second.1, first.1) < 0
    }
}
