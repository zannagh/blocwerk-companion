import Foundation

/// How long to wait before trying a failed call again: growing waits (2, 4, 8 … up to 60 seconds), or what the
/// instance asked for in `Retry-After`. 20 tries wait about 15 minutes in all, long enough for a Wi-Fi drop or a
/// restart of the instance. After that the call's error stops the upload; running it again later goes on from what
/// the instance holds. Refusals are never tried again.
struct ScanRetryPolicy: Sendable {
    var maxAttempts = 20
    var baseSeconds = 2.0
    var maxSeconds = 60.0

    /// The wait before attempt `attempt + 1` (attempt counts from 1), or nil when no further try is due.
    func delay(after attempt: Int, error: ScanUploadError) -> Duration? {
        guard error.isRetryable, attempt < maxAttempts else {
            return nil
        }
        if case .busy(_, let retryAfter?) = error, retryAfter > 0 {
            return .seconds(min(Double(retryAfter), maxSeconds))
        }
        return .seconds(min(baseSeconds * pow(2, Double(attempt - 1)), maxSeconds))
    }
}
