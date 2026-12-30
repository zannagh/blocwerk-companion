import CoreGraphics
import Foundation
@testable import Blocwerk

/// A made-up recognition: holds in rows, and the pieces a run of it brings.
struct RecognitionMadeUpStream {
    let ids: [UUID]
    let columns: Int

    init(holds: Int, columns: Int = 10) {
        ids = (0..<holds).map { _ in UUID() }
        self.columns = columns
    }

    func box(_ place: Int) -> CGRect {
        let cell = 1 / Double(columns)
        return CGRect(
            x: Double(place % columns) * cell + cell / 4, y: Double(place / columns) * cell + cell / 4,
            width: cell / 2, height: cell / 2)
    }

    var boxes: RecognitionPiece {
        .boxes(ids.enumerated().map { RecognitionBox(id: $0.element, box: box($0.offset)) })
    }

    var outlines: RecognitionPiece {
        .outlines(ids.enumerated().map { place, id in
            let box = box(place)
            let points = [
                CGPoint(x: box.minX, y: box.minY), CGPoint(x: box.maxX, y: box.minY),
                CGPoint(x: box.maxX, y: box.maxY), CGPoint(x: box.minX, y: box.maxY),
            ]
            return RecognitionOutline(id: id, points: points, color: nil)
        })
    }

    func pulls(_ direction: RecognitionPullGuess.Direction = .sure(CGVector(dx: 0, dy: 1))) -> RecognitionPiece {
        .pulls(ids.map { RecognitionPullGuess(id: $0, direction: direction) })
    }

    var whole: [RecognitionPiece] {
        [.searching(CGRect(x: 0, y: 0, width: 1, height: 1)), boxes, .found(ids.count), outlines, pulls(),
         .finished(hasPulls: true)]
    }
}
