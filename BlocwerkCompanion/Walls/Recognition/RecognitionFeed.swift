import Foundation

/// Asks about a running recognition once a second and hands on what changed.
enum RecognitionFeed {
    /// The answer since `version` of `attempt`; nil when none runs, or the instance restarted.
    typealias Ask = @Sendable (_ attempt: UUID?, _ since: Int?) async throws -> RecognitionAnswer?

    /// Ends with the recognition, or where the instance has nothing to watch. While none runs it goes on asking: a new
    /// photo's search can begin a little later than its page opens.
    static func stream(every pause: Duration = .seconds(1), _ ask: @escaping Ask) -> AsyncStream<RecognitionBatch> {
        AsyncStream { continuation in
            let task = Task {
                var reader = RecognitionReader()
                while !Task.isCancelled {
                    let step = await reader.read(ask)
                    // Cancelled while it asked: that is no lost connection.
                    guard !Task.isCancelled else {
                        break
                    }
                    if let batch = step.batch {
                        continuation.yield(batch)
                    }
                    if step.isLast {
                        break
                    }
                    try? await Task.sleep(for: step.wait ?? pause)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}

/// One look after the other at a running recognition.
private struct RecognitionReader {
    struct Step {
        var batch: RecognitionBatch?
        var isLast = false
        /// Longer than usual, when the instance asked for it.
        var wait: Duration?
    }

    private var translator = RecognitionTranslator()
    private var isLost = false
    private var isWaiting = false

    mutating func read(_ ask: RecognitionFeed.Ask) async -> Step {
        do {
            guard let answer = try await ask(translator.attempt, translator.version) else {
                return none()
            }
            return take(answer)
        } catch APIError.status(404), APIError.status(403), APIError.unauthorized {
            // An older instance, or nothing this reader may watch.
            return Step(batch: translator.nothing(), isLast: true)
        } catch APIError.rateLimited(let seconds) {
            return Step(wait: .seconds(max(seconds ?? 5, 1)))
        } catch {
            defer { isLost = true }
            let isNews = !isLost && translator.attempt != nil
            return Step(batch: isNews ? RecognitionBatch(pieces: [.connection(isLost: true)]) : nil)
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
        return Step(batch: batch, isLast: answer.isOver)
    }

    /// Said once, not with every look.
    private mutating func none() -> Step {
        defer { (isWaiting, isLost) = (true, false) }
        let batch = translator.nothing()
        return Step(batch: isWaiting ? nil : batch)
    }
}
