import Foundation
import Testing
@testable import Blocwerk

/// The check on an edited outline before it is saved.
struct OutlineCheckTests {
    private static func points(_ pairs: [(Double, Double)]) -> [DocumentPoint] {
        pairs.map { DocumentPoint(dx: $0.0, dy: $0.1) }
    }

    private static let square = points([(-0.05, -0.05), (0.05, -0.05), (0.05, 0.05), (-0.05, 0.05)])
    private static let bowTie = points([(-0.05, -0.05), (0.05, 0.05), (0.05, -0.05), (-0.05, 0.03)])

    /// `count` points on a circle.
    private static func circle(_ count: Int) -> [DocumentPoint] {
        points((0..<count).map { i in
            let angle = Double(i) / Double(count) * 2 * .pi
            return (0.05 * cos(angle), 0.05 * sin(angle))
        })
    }

    private static func problem(
        _ points: [DocumentPoint],
        x: Double = 0.5,
        isControl: Bool = false
    ) -> String? {
        OutlineCheck.problem(x: x, y: 0.5, points: points, isControl: isControl)
    }

    @Test func aSquareIsSimple_ABowTieIsNot() {
        #expect(OutlineCheck.isSimple(Self.square))
        #expect(!OutlineCheck.isSimple(Self.bowTie))
        #expect(abs(OutlineCheck.area(Self.square) - 0.01) < 1e-12)
    }

    /// Edges that follow each other share a point, also in one line; others must not even touch.
    @Test func onlyNeighboursMayTouch() {
        #expect(OutlineCheck.isSimple(Self.points([(0, 0), (1, 0), (2, 0), (2, 1), (0, 1)])))
        #expect(!OutlineCheck.isSimple(Self.points([(0, 0), (2, 0), (2, 2), (1, 0), (0, 2)])))
    }

    @Test func saysWhatIsWrong() {
        let line = Self.points([(0, 0), (0.01, 0), (0.02, 0)])
        let invalid = Self.square + [DocumentPoint(dx: .nan, dy: 0)]

        #expect(Self.problem(Self.square) == nil)
        #expect(Self.problem(Array(Self.square.prefix(2))) == "An outline needs at least three points.")
        #expect(Self.problem(Self.circle(401)) == "An outline can have at most 400 points.")
        #expect(Self.problem(invalid) == "The outline has an invalid point.")
        #expect(Self.problem(Self.square, x: 0.02) == "The outline must stay on the photo.")
        #expect(Self.problem(line) == "The outline has no area left.")
        #expect(Self.problem(Self.bowTie) == "The outline would cross itself.")
    }

    @Test func controlPointsHaveTheirOwnLimit() {
        #expect(Self.problem(Self.circle(33)) == nil)
        #expect(Self.problem(Self.circle(33), isControl: true) == "An outline can have at most 32 points.")
    }

    /// The curve bulges past the square through its control points, here over the photo's edge.
    @Test func controlPointsAreJudgedByTheirCurve() {
        #expect(Self.problem(Self.square, x: 0.05) == nil)
        #expect(Self.problem(Self.square, x: 0.05, isControl: true) == "The outline must stay on the photo.")
    }
}
