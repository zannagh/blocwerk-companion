import Foundation

/// How long the live sync waits before it asks again, as the offline client's `SyncDelays`. Every wait is spread by a
/// jitter in [0, 1), so a gym's phones behind one address never come back together.
enum ReconnectDelays {
    private static let networkSteps: [Double] = [5, 30, 120]
    private static let refusedSteps: [Double] = [30, 60, 120, 300]

    /// The n-th network failure in a row (1-based): 5 s, 30 s, then 120 s, each ±50 %.
    static func network(failures: Int, jitter: Double) -> Duration {
        .seconds(networkSteps[min(max(failures, 1), networkSteps.count) - 1] * (0.5 + jitter))
    }

    /// The n-th stream in a row refused before it delivered anything while `/changes` answered (a stream cap's 429, a
    /// proxy that blocks SSE): 30 s, 60 s, 120 s, then 5 min, each plus 0–20 %.
    static func streamRefused(failures: Int, jitter: Double) -> Duration {
        .seconds(refusedSteps[min(max(failures, 1), refusedSteps.count) - 1] * (1 + 0.2 * jitter))
    }

    /// A 429: the server's `Retry-After` (5 s when it sends none) plus 0–20 %.
    static func retryAfter(seconds: Double?, jitter: Double) -> Duration {
        .seconds((seconds.flatMap { $0 > 0 ? $0 : nil } ?? 5) * (1 + 0.2 * jitter))
    }

    /// After a `bye`: a random 0–3 s, since a shutdown says bye to every client at once.
    static func bye(jitter: Double) -> Duration {
        .seconds(3 * jitter)
    }

    /// How often `/changes` is polled while the stream is down.
    static let poll: Duration = .seconds(20)
}
