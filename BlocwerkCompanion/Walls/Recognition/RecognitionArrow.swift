import CoreGraphics
import Foundation

/// Where a hold's pull arrow goes, in the points of the drawn photo. A question mark is one without a length.
struct RecognitionArrow: Equatable, Sendable {
    let start: CGPoint
    let tip: CGPoint

    /// All lengths in screen points, times `scale`, which makes them smaller where the holds are small.
    struct Measures: Equatable, Sendable {
        let scale: Double

        init(meanRadius: Double) {
            scale = min(max(meanRadius / 15, 0.55), 1.15)
        }

        /// Between a hold's outline and its arrow.
        var gap: Double { 4.5 * scale }
        /// What an arrow keeps free on each side of its lines.
        var clearance: Double { 2.5 * scale }
        var longest: Double { 27 * scale }
        var questionRadius: Double { 7.5 * scale }
        /// From the lower side of a hold's box to the middle of its question mark.
        var questionGap: Double { 10 * scale }

        func full(radius: Double, isUnsure: Bool) -> Double {
            min(max(0.85 * radius, (isUnsure ? 23 : 15) * scale), longest)
        }

        func shortest(isUnsure: Bool) -> Double {
            (isUnsure ? 16 : 10) * scale
        }

        func head(length: Double) -> Double {
            min(6.4 * scale, length * 0.6)
        }
    }

    /// The zoom steps at which arrows are placed anew: not at every frame of a pinch.
    static func step(for zoom: Double) -> Double {
        [1, 1.5, 2, 3, 4, 6, 8].last { $0 <= zoom + 0.001 } ?? 1
    }

    /// The longest arrow from full length down to the shortest readable one that lies over no other outline and stays on
    /// the photo; nil when even that one does not. `others` are the outlines near by.
    static func fit(
        centre: CGPoint, outline: [CGPoint], direction: CGVector, radius: Double, isUnsure: Bool, measures: Measures,
        others: [RecognitionOutline], photo: CGSize
    ) -> RecognitionArrow? {
        let full = measures.full(radius: radius, isUnsure: isUnsure)
        let shortest = measures.shortest(isUnsure: isUnsure)
        for length in [full, full * 0.8, full * 0.6, shortest] where length >= shortest {
            let arrow = make(
                centre: centre, outline: outline, direction: direction, radius: radius, length: length, measures: measures)
            if arrow.isFree(of: others, on: photo, measures: measures) {
                return arrow
            }
        }
        return nil
    }

    static func make(
        centre: CGPoint, outline: [CGPoint], direction: CGVector, radius: Double, length: Double, measures: Measures
    ) -> RecognitionArrow {
        let size = max(hypot(direction.dx, direction.dy), .ulpOfOne)
        let unit = CGVector(dx: direction.dx / size, dy: direction.dy / size)
        let edge = RecognitionGeometry.edge(of: outline, from: centre, along: unit)
        let from = (edge > 0 ? edge : radius) + measures.gap
        let along = { (distance: Double) in CGPoint(x: centre.x + unit.dx * distance, y: centre.y + unit.dy * distance) }
        return RecognitionArrow(start: along(from), tip: along(from + length))
    }

    /// The place of a question mark, below its hold.
    static func question(below box: CGRect, measures: Measures) -> RecognitionArrow {
        let place = CGPoint(x: box.midX, y: box.maxY + measures.questionGap)
        return RecognitionArrow(start: place, tip: place)
    }

    var isQuestion: Bool {
        start == tip
    }

    /// The two ends of the head's strokes; the third point is the tip.
    func headEnds(_ measures: Measures) -> (CGPoint, CGPoint) {
        let length = max(hypot(tip.x - start.x, tip.y - start.y), .ulpOfOne)
        let (dx, dy) = ((tip.x - start.x) / length, (tip.y - start.y) / length)
        let head = measures.head(length: length)
        let side = head * 0.8
        return (
            CGPoint(x: tip.x - dx * head - dy * side, y: tip.y - dy * head + dx * side),
            CGPoint(x: tip.x - dx * head + dy * side, y: tip.y - dy * head - dx * side))
    }

    /// The photo's edge counts like another hold's outline.
    func isFree(of others: [RecognitionOutline], on photo: CGSize, measures: Measures) -> Bool {
        let room = room(measures)
        return room.minX >= 0 && room.minY >= 0 && room.maxX <= photo.width && room.maxY <= photo.height
            && !others.contains { lies(over: $0, measures: measures) }
    }

    /// The lines with what they keep free on each side.
    private func room(_ measures: Measures) -> CGRect {
        let free = measures.clearance + (isQuestion ? measures.questionRadius : 0)
        let ends = isQuestion ? (tip, tip) : headEnds(measures)
        return RecognitionGeometry.bounds([start, tip, ends.0, ends.1]).insetBy(dx: -free, dy: -free)
    }

    func lies(over other: RecognitionOutline, measures: Measures) -> Bool {
        let free = measures.clearance + (isQuestion ? measures.questionRadius : 0)
        let ends = isQuestion ? (tip, tip) : headEnds(measures)
        guard room(measures).intersects(other.bounds) else {
            return false
        }
        if RecognitionGeometry.contains(other.points, start) || RecognitionGeometry.contains(other.points, tip) {
            return true
        }
        let lines = isQuestion ? [(tip, tip)] : [(start, tip), (ends.0, tip), (ends.1, tip)]
        return RecognitionGeometry.edges(other.points).contains { edge in
            lines.contains { RecognitionGeometry.distance($0, edge) < free }
        }
    }
}
