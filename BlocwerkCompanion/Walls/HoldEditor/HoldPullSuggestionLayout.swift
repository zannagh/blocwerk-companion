import CoreGraphics
import Foundation

/// Where the suggested pull directions stand on a photo of one size, by the rules of the live view of a hold search:
/// shorter where a neighbour is close, none where there is no room, in full for the chosen hold.
struct HoldPullSuggestionLayout: Sendable {
    struct Place: Equatable, Sendable {
        let id: UUID
        let arrow: RecognitionArrow
        let isGuess: Bool
        let isChosen: Bool
    }

    let measures: RecognitionArrow.Measures
    let places: [Place]

    init(_ holds: [EditedHold], shown: Set<UUID>, chosen: UUID?, size: CGSize) {
        let bases = Self.bases(holds, size: size)
        let found = holds.enumerated().map { index, hold in
            Self.found(hold, id: index, isVolume: bases.contains(hold.id), showsPull: shown.contains(hold.id), size: size)
        }
        let layout = RecognitionLayout(holds: found, size: size)
        measures = layout.measures
        places = zip(holds, found).compactMap { hold, found in
            let isChosen = hold.id == chosen
            guard found.pull != nil, let arrow = isChosen ? layout.fullArrow(found) : layout.arrows[found.id] else {
                return nil
            }
            return Place(id: hold.id, arrow: arrow, isGuess: hold.proposedPull?.isSure == false, isChosen: isChosen)
        }
    }

    private static func found(_ hold: EditedHold, id: Int, isVolume: Bool, showsPull: Bool, size: CGSize) -> RecognitionHold {
        let tall = hold.radius * size.width / size.height
        let circle = CGRect(x: hold.x - hold.radius, y: hold.y - tall, width: hold.radius * 2, height: tall * 2)
        let outline = hold.shapePoints.flatMap { $0.count < 3 ? nil : $0.map { CGPoint(x: hold.x + $0.dx, y: hold.y + $0.dy) } }
        return RecognitionHold(
            id: id, box: outline.map(RecognitionGeometry.bounds) ?? circle, isVolume: isVolume, isTraced: outline != nil,
            outline: outline, pull: showsPull ? hold.proposedPull?.direction : nil)
    }

    /// The holds another one of less than half their size lies on: those are not in its arrow's way.
    private static func bases(_ holds: [EditedHold], size: CGSize) -> Set<UUID> {
        let sorted = holds.sorted { $0.x < $1.x }
        return Set(holds.filter { base in
            let reach = base.radius * size.width
            var low = 0, high = sorted.count
            while low < high {
                let middle = (low + high) / 2
                (low, high) = sorted[middle].x < base.x - base.radius ? (middle + 1, high) : (low, middle)
            }
            return sorted[low...].prefix { $0.x <= base.x + base.radius }.contains {
                $0.id != base.id && $0.radius * 2 < base.radius && abs($0.y - base.y) * size.height < reach
            }
        }.map(\.id))
    }
}
