import CoreGraphics
import Foundation

/// Turns the instance's answers, one after the other, into the pieces the view draws.
struct RecognitionTranslator: Sendable {
    private(set) var attempt: UUID?
    private(set) var version: Int?
    private var boxed: Set<Int> = []
    private var outlined: Set<Int> = []
    private var isSearching = false
    private var isCounted = false
    private var hasPulls = false

    mutating func batch(for answer: RecognitionAnswer) -> RecognitionBatch {
        var pieces: [RecognitionPiece] = []
        let isFirst = attempt == nil
        if attempt != nil, attempt != answer.attempt {
            self = RecognitionTranslator()
            pieces.append(.restart)
        }
        (attempt, version) = (answer.attempt, answer.version)
        let isDetecting = answer.stage == "Detecting"
        if isDetecting, !isSearching {
            isSearching = true
            pieces.append(.searching(CGRect(x: 0, y: 0, width: 1, height: 1)))
        }
        pieces += holdPieces(answer.holds)
        if !isDetecting, !isCounted, !boxed.isEmpty {
            isCounted = true
            pieces.append(.found(boxed.count))
        }
        if answer.stage == "Done" {
            pieces.append(.finished(hasPulls: hasPulls))
        } else if answer.stage == "Failed" {
            pieces.append(.failed)
        }
        // A first answer past the search is what happened while nobody looked.
        return RecognitionBatch(pieces: pieces, isBacklog: isFirst && !isDetecting)
    }

    private mutating func holdPieces(_ holds: [RecognitionAnswer.Hold]) -> [RecognitionPiece] {
        var boxes: [RecognitionBox] = []
        var outlines: [RecognitionOutline] = []
        var pulls: [RecognitionPullGuess] = []
        for hold in holds {
            let box = CGRect(x: hold.x, y: hold.y, width: hold.width, height: hold.height)
            if boxed.insert(hold.id).inserted {
                boxes.append(RecognitionBox(id: hold.id, box: box))
            }
            if hold.traced, outlined.insert(hold.id).inserted {
                let points = (hold.shape ?? []).map { CGPoint(x: box.midX + $0.dx, y: box.midY + $0.dy) }
                outlines.append(RecognitionOutline(id: hold.id, points: points, color: hold.color))
            }
            if let pull = hold.proposedPull {
                hasPulls = true
                pulls.append(RecognitionPullGuess(id: hold.id, direction: pull.direction))
            }
        }
        var pieces: [RecognitionPiece] = []
        if !boxes.isEmpty {
            pieces.append(.boxes(boxes))
        }
        if !outlines.isEmpty {
            pieces.append(.outlines(outlines))
        }
        if !pulls.isEmpty {
            pieces.append(.pulls(pulls))
        }
        return pieces
    }
}
