import Foundation

/// How often a recording may go on in a new segment after its video broke off.
struct VideoRestarts {
    /// Failures in a row, each without a good stretch before it, until the recording stops.
    static let most = 5
    /// Seconds of frames left out before the next try: whatever broke gets a moment to recover.
    static let wait: TimeInterval = 1
    /// A segment this long counts as a good stretch.
    static let goodStretch: TimeInterval = 10

    private var inARow = 0
    private var notBefore: TimeInterval?

    /// - Parameter lasted: seconds the broken segment had recorded.
    /// - Returns: false when the recording has to stop.
    mutating func allow(at time: TimeInterval, lasted: TimeInterval) -> Bool {
        inARow = lasted >= Self.goodStretch ? 1 : inARow + 1
        notBefore = time + Self.wait
        return inARow <= Self.most
    }

    /// Whether frames are still left out.
    func isWaiting(at time: TimeInterval) -> Bool {
        notBefore.map { time < $0 } ?? false
    }
}
