import Foundation

/// One look after the other at a running recognition.
struct RecognitionReader: Sendable {
    struct Step {
        var batch: RecognitionBatch?
        var isLast = false
        /// Longer than usual, when the instance asked for it.
        var wait: Duration?
    }

    /// The recognition is over, or there is nothing this reader may watch: not asked again.
    private(set) var isEnded = false
    private var translator = RecognitionTranslator()
    private var isLost = false
    private var isWaiting = false
    /// Failures in a row.
    private var failures = 0

    mutating func read(_ ask: RecognitionFeed.Ask) async -> Step {
        do {
            let answer = try await ask(translator.attempt, translator.version)
            failures = 0
            guard let answer else {
                return none()
            }
            return take(answer)
        } catch APIError.status(404), APIError.status(403), APIError.unauthorized {
            // An older instance, or nothing this reader may watch.
            isEnded = true
            return Step(batch: translator.nothing(), isLast: true)
        } catch APIError.rateLimited(let seconds) {
            return Step(wait: .seconds(max(seconds ?? 5, 1)))
        } catch {
            defer { isLost = true }
            let isNews = !isLost && translator.attempt != nil
            failures += 1
            // Longer each time: 1, 2, 4, 8, then 10 seconds.
            let wait = Duration.seconds(min(1 << min(failures - 1, 4), 10))
            return Step(batch: isNews ? RecognitionBatch(pieces: [.connection(isLost: true)]) : nil, wait: wait)
        }
    }

    private mutating func take(_ answer: RecognitionAnswer) -> Step {
        let isWatched = translator.attempt != nil
        if !isWatched, answer.isOver {
            return none()
        }
        var batch = translator.batch(for: answer)
        if isLost, isWatched {
            batch.pieces.insert(.connection(isLost: false), at: 0)
        }
        (isLost, isWaiting) = (false, false)
        isEnded = answer.isOver
        return Step(batch: batch, isLast: answer.isOver)
    }

    /// Said once, not with every look.
    private mutating func none() -> Step {
        defer { (isWaiting, isLost) = (true, false) }
        let batch = translator.nothing()
        return Step(batch: isWaiting ? nil : batch)
    }
}
