import Foundation

/// Asks about a running recognition once a second and hands on what changed.
enum RecognitionFeed {
    /// The answer since `version` of `attempt`; nil when none runs, or the instance restarted.
    typealias Ask = @Sendable (_ attempt: UUID?, _ since: Int?) async throws -> RecognitionAnswer?

    static func stream(every pause: Duration = .seconds(1), _ ask: @escaping Ask) -> AsyncStream<RecognitionBatch> {
        AsyncStream { continuation in
            let task = Task {
                var translator = RecognitionTranslator()
                var isLost = false
                while !Task.isCancelled {
                    do {
                        guard let answer = try await ask(translator.attempt, translator.version) else {
                            continuation.yield(RecognitionBatch(pieces: [.unavailable]))
                            break
                        }
                        if isLost {
                            isLost = false
                            continuation.yield(RecognitionBatch(pieces: [.connection(isLost: false)]))
                        }
                        continuation.yield(translator.batch(for: answer))
                        if answer.stage == "Done" || answer.stage == "Failed" {
                            break
                        }
                    } catch APIError.status(404), APIError.status(403), APIError.unauthorized {
                        // An older instance, or nothing this reader may watch.
                        continuation.yield(RecognitionBatch(pieces: [.unavailable]))
                        break
                    } catch {
                        if !isLost, !Task.isCancelled {
                            isLost = true
                            continuation.yield(RecognitionBatch(pieces: [.connection(isLost: true)]))
                        }
                    }
                    try? await Task.sleep(for: pause)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
