import CoreGraphics
import Foundation
@testable import Blocwerk

/// A made-up recognition: holds in rows, and the pieces a run of it brings.
struct RecognitionMadeUpStream {
    let ids: [Int]
    let columns: Int

    init(holds: Int, columns: Int = 10) {
        ids = Array(0..<holds)
        self.columns = columns
    }

    private func hold(_ place: Int) -> RecognitionHold {
        let cell = 1 / Double(columns)
        return RecognitionHold(id: place, box: CGRect(
            x: Double(place % columns) * cell + cell / 4, y: Double(place / columns) * cell + cell / 4,
            width: cell / 2, height: cell / 2))
    }

    private var traced: [RecognitionHold] {
        ids.map { place in
            var hold = hold(place)
            hold.isTraced = true
            // As many points as a real outline has.
            hold.outline = (0..<48).map { step in
                let angle = Double(step) / 48 * 2 * .pi
                let far = 0.42 + 0.08 * sin(3 * angle)
                return CGPoint(
                    x: hold.box.midX + hold.box.width * far * cos(angle), y: hold.box.midY + hold.box.height * far * sin(angle))
            }
            return hold
        }
    }

    var boxes: RecognitionPiece {
        .holds(ids.map(hold))
    }

    var outlines: RecognitionPiece {
        .holds(traced)
    }

    func pulls(_ direction: RecognitionPull = .sure(CGVector(dx: 0, dy: 1))) -> RecognitionPiece {
        .holds(traced.map { hold in
            var hold = hold
            hold.pull = direction
            return hold
        })
    }

    var whole: [RecognitionPiece] {
        [.searching, .found(ids.count), boxes, outlines, .saving, .directing(ids.count), pulls(), .finished]
    }
}
