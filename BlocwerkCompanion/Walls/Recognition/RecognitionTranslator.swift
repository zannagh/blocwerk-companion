import Foundation

/// Turns the instance's answers, one after the other, into the pieces the view draws.
struct RecognitionTranslator: Sendable {
    private(set) var attempt: UUID?
    private(set) var version: Int?
    private var stage: String?
    private var isCounted = false
    private var directions = 0
    /// Whoever saw that none ran sees the next one from its start, however fast it is.
    private var hasWaited = false

    mutating func batch(for answer: RecognitionAnswer) -> RecognitionBatch {
        let isFirst = attempt == nil
        if isFirst, answer.isOver {
            // An ended search is the page's to show: it reads the stored holds.
            return nothing()
        }
        var pieces: [RecognitionPiece] = []
        if !isFirst, attempt != answer.attempt {
            self = RecognitionTranslator()
            pieces.append(.restart)
        }
        let isNews = stage != answer.stage
        (attempt, version, stage) = (answer.attempt, answer.version, answer.stage)
        let isDetecting = answer.stage == "Detecting"
        if isNews, isDetecting {
            pieces.append(.searching)
        }
        if !isDetecting, answer.stage != "Failed", !isCounted {
            isCounted = true
            pieces.append(.found(answer.holdCount))
        }
        if let count = answer.directionCount, count != directions {
            directions = count
            pieces.append(.directing(count))
        }
        if !answer.holds.isEmpty {
            pieces.append(.holds(answer.holds.map(\.hold)))
        }
        if isNews {
            switch answer.stage {
            case "Saving": pieces.append(.saving)
            case "Done": pieces += (answer.directionsPending.map { [.goesOn($0)] } ?? []) + [.finished]
            case "Failed": pieces.append(.failed)
            default: break
            }
        }
        return RecognitionBatch(pieces: pieces, isBacklog: isFirst && !isDetecting && !hasWaited)
    }

    /// None runs: what was known is forgotten.
    mutating func nothing() -> RecognitionBatch {
        self = RecognitionTranslator()
        hasWaited = true
        return RecognitionBatch(pieces: [.unavailable])
    }
}

extension RecognitionAnswer {
    var isOver: Bool {
        stage == "Done" || stage == "Failed"
    }
}
