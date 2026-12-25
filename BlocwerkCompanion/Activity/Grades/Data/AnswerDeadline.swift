import Foundation

/// Waits for a request's answer only so long: then it is cancelled and counts as timed out.
enum AnswerDeadline {
    static func run<Answer: Sendable>(
        _ limit: Duration, _ request: @escaping @Sendable () async throws -> Answer
    ) async throws -> Answer {
        try await withThrowingTaskGroup(of: Answer?.self) { group in
            group.addTask { try await request() }
            group.addTask {
                try await Task.sleep(for: limit)
                return nil
            }
            defer { group.cancelAll() }
            guard let first = try await group.next(), let answer = first else {
                throw URLError(.timedOut)
            }
            return answer
        }
    }
}
