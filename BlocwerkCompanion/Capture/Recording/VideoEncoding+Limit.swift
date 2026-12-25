import Foundation

extension VideoEncoding {
    /// Closes the file, but gives up after so many seconds: an encoder that stopped taking frames
    /// may never answer, and the scan would stay at "finishing" for good. What is on disk stays.
    ///
    /// The seconds are counted one by one, so that the time iOS kept the app asleep counts as one
    /// and not as all of them.
    func finish(within seconds: Int) async throws {
        let (answers, answer) = AsyncThrowingStream<Void, any Error>.makeStream()
        // On its own, not in a task group: a group would wait for the encoder that never answers.
        Task {
            do {
                try await finish()
                answer.yield()
            } catch {
                answer.finish(throwing: error)
            }
        }
        let clock = Task {
            for _ in 0..<seconds {
                try await Task.sleep(for: .seconds(1))
            }
            answer.finish(throwing: RecordingError.closingStalled)
        }
        defer { clock.cancel() }
        for try await _ in answers {
            return
        }
        throw CancellationError()
    }
}
