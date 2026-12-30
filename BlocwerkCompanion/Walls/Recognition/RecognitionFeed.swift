import Foundation

/// Asks about a running recognition once a second and hands on what changed.
enum RecognitionFeed {
    /// The answer since `version` of `attempt`; nil when none runs, or the instance restarted.
    typealias Ask = @Sendable (_ attempt: UUID?, _ since: Int?) async throws -> RecognitionAnswer?

    /// Ends with the recognition, or where the instance has nothing to watch. While none runs it goes on asking: a new
    /// photo's search can begin a little later than its page opens.
    static func stream(
        every pause: Duration = .seconds(1), memory: RecognitionMemory = RecognitionMemory(), _ ask: @escaping Ask
    ) -> AsyncStream<RecognitionBatch> {
        AsyncStream { continuation in
            let task = Task {
                while !Task.isCancelled {
                    var reader = await memory.reader
                    guard !reader.isEnded else {
                        break
                    }
                    let step = await reader.read(ask)
                    // Cancelled while it asked: that is no lost connection, and what nobody got is asked for again.
                    guard !Task.isCancelled else {
                        break
                    }
                    await memory.keep(reader)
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
