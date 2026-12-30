import CoreGraphics
import Foundation

/// Where a hold's pull arrow goes, in the points of the drawn photo.
struct RecognitionArrow: Equatable, Sendable {
    let start: CGPoint
    let tip: CGPoint

    /// All lengths in screen points, times `scale`, which makes them smaller where the holds are small.
    struct Measures: Equatable, Sendable {
        let scale: Double

        init(meanRadius: Double) {
            scale = min(max(meanRadius / 15, 0.55), 1.15)
        }

        var gap: Double { 4.5 * scale }
        var clearance: Double { 2.5 * scale }

        func full(radius: Double, isUnsure: Bool) -> Double {
            min(max(0.85 * radius, (isUnsure ? 23 : 15) * scale), 27 * scale)
        }

        func shortest(isUnsure: Bool) -> Double {
            (isUnsure ? 16 : 10) * scale
        }
    }

    /// The zoom steps at which arrows are placed anew: not at every frame of a pinch.
    static func step(for zoom: Double) -> Double {
        [1, 1.5, 2, 3, 4, 6, 8].last { $0 <= zoom + 0.001 } ?? 1
    }

    /// The longest arrow from full length down to the shortest readable one that lies over no other outline; nil when
    /// even that one does. `others` are the outlines near by.
    static func fit(
        centre: CGPoint, outline: [CGPoint], direction: CGVector, radius: Double, isUnsure: Bool, measures: Measures,
        others: [[CGPoint]]
    ) -> RecognitionArrow? {
        let full = measures.full(radius: radius, isUnsure: isUnsure)
        let shortest = measures.shortest(isUnsure: isUnsure)
        for length in [full, full * 0.8, full * 0.6, shortest] where length >= shortest {
            let arrow = make(centre: centre, outline: outline, direction: direction, length: length, measures: measures)
            if !others.contains(where: { arrow.lies(over: $0, within: measures.clearance) }) {
                return arrow
            }
        }
        return nil
    }

    static func make(
        centre: CGPoint, outline: [CGPoint], direction: CGVector, length: Double, measures: Measures
    ) -> RecognitionArrow {
        let size = max(hypot(direction.dx, direction.dy), .ulpOfOne)
        let unit = CGVector(dx: direction.dx / size, dy: direction.dy / size)
        let from = RecognitionGeometry.edge(of: outline, from: centre, along: unit) + measures.gap
        let along = { (distance: Double) in CGPoint(x: centre.x + unit.dx * distance, y: centre.y + unit.dy * distance) }
        return RecognitionArrow(start: along(from), tip: along(from + length))
    }

    func lies(over polygon: [CGPoint], within clearance: Double) -> Bool {
        RecognitionGeometry.contains(polygon, start) || RecognitionGeometry.contains(polygon, tip)
            || RecognitionGeometry.edges(polygon).contains { a, b in
                RecognitionGeometry.distance((start, tip), (a, b)) < clearance
            }
    }
}
