import CoreGraphics
import Foundation

/// A hold's outline in the points of the drawn photo.
struct RecognitionOutline: Equatable, Sendable {
    let points: [CGPoint]
    let bounds: CGRect

    init(_ points: [CGPoint]) {
        (self.points, bounds) = (points, RecognitionGeometry.bounds(points))
    }
}

/// Every hold's outline and arrow in the points of the drawn photo, for one zoom step and size. An arrow is placed once;
/// again only when its own hold or an outline near it changes.
struct RecognitionLayout: Sendable {
    /// The photo's at the zoom step, not at the zoom of this moment.
    let size: CGSize
    let measures: RecognitionArrow.Measures
    private(set) var outlines: [Int: RecognitionOutline] = [:]
    /// Missing where the arrow would lie over another hold or leave the photo at this zoom.
    private(set) var arrows: [Int: RecognitionArrow] = [:]
    private var pulled: [Int: RecognitionHold] = [:]
    private var grid: RecognitionGrid

    init(holds: [RecognitionHold], size: CGSize) {
        self.size = size
        // A large volume says nothing about how small the holds are.
        let radii = holds.filter { !$0.isVolume }.map { $0.radius(in: size) }
        let mean = radii.isEmpty ? 15 : radii.reduce(0, +) / Double(radii.count)
        measures = .init(meanRadius: mean)
        grid = RecognitionGrid(side: max(4 * mean, 1))
        update(holds)
    }

    /// Takes holds that are new or have changed.
    mutating func update(_ changed: [RecognitionHold]) {
        // The arrows placed before these came.
        let earlier = pulled
        var placing: Set<Int> = []
        for hold in changed {
            let outline = RecognitionOutline(hold.shape(in: size))
            if outline != outlines[hold.id] {
                outlines[hold.id] = outline
                placing.insert(hold.id)
                // Holds sit on volumes, so an arrow may lie over one.
                if !hold.isVolume {
                    grid.insert(hold.id, outline.bounds)
                    if !earlier.isEmpty {
                        let around = grid.ids(in: outline.bounds.insetBy(dx: -reach, dy: -reach))
                        placing.formUnion(around.filter { earlier[$0] != nil })
                    }
                }
            }
            if pulled[hold.id]?.pull != hold.pull {
                placing.insert(hold.id)
            }
            pulled[hold.id] = hold.pull == nil ? nil : hold
        }
        for id in placing {
            arrows[id] = pulled[id].flatMap(placed)
        }
    }

    /// The full arrow, whatever lies under it: for the hold that was tapped.
    func fullArrow(_ hold: RecognitionHold) -> RecognitionArrow? {
        guard let outline = outlines[hold.id] else {
            return nil
        }
        guard let (direction, isUnsure) = direction(of: hold) else {
            let box = CGRect(
                x: hold.box.minX * size.width, y: hold.box.minY * size.height, width: hold.box.width * size.width,
                height: hold.box.height * size.height)
            return hold.pull == nil ? nil : .question(below: box, measures: measures)
        }
        let radius = hold.radius(in: size)
        return .make(
            centre: hold.centre(in: size), outline: outline.points, direction: direction, radius: radius,
            length: measures.full(radius: radius, isUnsure: isUnsure), measures: measures)
    }

    /// How many of the arrows that are drawn are a guess, and how many a question mark.
    var marks: RecognitionWords.Marks {
        arrows.keys.reduce(into: .init()) { marks, id in
            switch pulled[id]?.pull {
            case .unsure?: marks.guessed += 1
            case .unknown?: marks.missing += 1
            default: break
            }
        }
    }

    /// The farthest an arrow gets from its hold's outline.
    private var reach: Double {
        measures.gap + measures.longest + measures.questionRadius + measures.clearance
    }

    private func placed(_ hold: RecognitionHold) -> RecognitionArrow? {
        guard let outline = outlines[hold.id], let full = fullArrow(hold) else {
            return nil
        }
        let room = RecognitionGeometry.bounds([full.start, full.tip]).insetBy(dx: -reach / 2, dy: -reach / 2)
        let others = grid.ids(in: room).filter { $0 != hold.id }.compactMap { outlines[$0] }
        guard let (direction, isUnsure) = direction(of: hold) else {
            return full.isFree(of: others, on: size, measures: measures) ? full : nil
        }
        return .fit(
            centre: hold.centre(in: size), outline: outline.points, direction: direction, radius: hold.radius(in: size),
            isUnsure: isUnsure, measures: measures, others: others, photo: size)
    }

    /// In points; nil for an unknown one.
    private func direction(of hold: RecognitionHold) -> (CGVector, isUnsure: Bool)? {
        let scaled = { (vector: CGVector) in CGVector(dx: vector.dx * size.width, dy: vector.dy * size.height) }
        return switch hold.pull {
        case .sure(let vector)?: (scaled(vector), false)
        case .unsure(let vector)?: (scaled(vector), true)
        case .unknown?, nil: nil
        }
    }
}
