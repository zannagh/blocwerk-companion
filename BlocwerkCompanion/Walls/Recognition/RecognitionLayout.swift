import CoreGraphics
import Foundation

/// Every hold's outline and arrow in the points of the drawn photo, worked out once per zoom step and size.
struct RecognitionLayout: Equatable, Sendable {
    let size: CGSize
    let measures: RecognitionArrow.Measures
    private(set) var outlines: [UUID: [CGPoint]] = [:]
    /// Missing where the arrow would lie over another hold at this zoom.
    private(set) var arrows: [UUID: RecognitionArrow] = [:]

    /// `size` is the photo's at the zoom step, not at the zoom of this moment.
    init(holds: [RecognitionHold], size: CGSize) {
        self.size = size
        let radii = holds.map { Self.radius($0, size) }
        measures = .init(meanRadius: radii.isEmpty ? 15 : radii.reduce(0, +) / Double(radii.count))
        for hold in holds {
            outlines[hold.id] = hold.shape.map { Self.point($0, size) }
        }
        let near = Neighbours(holds: holds, size: size, reach: measures.full(radius: 100, isUnsure: true) + measures.gap)
        for (hold, radius) in zip(holds, radii) {
            arrows[hold.id] = arrow(hold, radius: radius, others: near.ids(around: hold).compactMap { outlines[$0] })
        }
    }

    static func point(_ share: CGPoint, _ size: CGSize) -> CGPoint {
        CGPoint(x: share.x * size.width, y: share.y * size.height)
    }

    static func radius(_ hold: RecognitionHold, _ size: CGSize) -> Double {
        (hold.box.width * size.width + hold.box.height * size.height) / 4
    }

    /// The full arrow, whatever lies under it: for the hold that was tapped.
    func fullArrow(_ hold: RecognitionHold) -> RecognitionArrow? {
        guard let (direction, isUnsure) = direction(of: hold), let outline = outlines[hold.id] else {
            return nil
        }
        let length = measures.full(radius: Self.radius(hold, size), isUnsure: isUnsure)
        let centre = Self.point(CGPoint(x: hold.box.midX, y: hold.box.midY), size)
        return .make(centre: centre, outline: outline, direction: direction, length: length, measures: measures)
    }

    private func arrow(_ hold: RecognitionHold, radius: Double, others: [[CGPoint]]) -> RecognitionArrow? {
        guard let (direction, isUnsure) = direction(of: hold), let outline = outlines[hold.id] else {
            return nil
        }
        return .fit(
            centre: Self.point(CGPoint(x: hold.box.midX, y: hold.box.midY), size), outline: outline, direction: direction,
            radius: radius, isUnsure: isUnsure, measures: measures, others: others)
    }

    /// In points; an unknown one stands below its hold, where its question mark goes.
    private func direction(of hold: RecognitionHold) -> (CGVector, Bool)? {
        let scaled = { (vector: CGVector) in CGVector(dx: vector.dx * size.width, dy: vector.dy * size.height) }
        return switch hold.pull {
        case .sure(let vector)?: (scaled(vector), false)
        case .unsure(let vector)?: (scaled(vector), true)
        case .unknown?: (CGVector(dx: 0, dy: 1), false)
        case nil: nil
        }
    }
}

/// Which holds lie near which, by a grid: 1,200 holds are not held against each other one by one.
private struct Neighbours {
    private var cells: [SIMD2<Int>: [UUID]] = [:]
    private let size: CGSize
    private let side: Double

    init(holds: [RecognitionHold], size: CGSize, reach: Double) {
        self.size = size
        let widest = holds.map { max($0.box.width * size.width, $0.box.height * size.height) }.max() ?? 0
        side = max(widest + reach, 1)
        for hold in holds {
            cells[cell(hold), default: []].append(hold.id)
        }
    }

    func ids(around hold: RecognitionHold) -> [UUID] {
        let middle = cell(hold)
        var found: [UUID] = []
        for x in -1...1 {
            for y in -1...1 {
                found += cells[middle &+ SIMD2(x, y)] ?? []
            }
        }
        return found.filter { $0 != hold.id }
    }

    private func cell(_ hold: RecognitionHold) -> SIMD2<Int> {
        SIMD2(Int(hold.box.midX * size.width / side), Int(hold.box.midY * size.height / side))
    }
}
