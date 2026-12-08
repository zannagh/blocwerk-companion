import Foundation

/// Decides when "Slower" shows: only once the expected blur stayed above the limit for half a
/// second, and until it stayed clearly below it for a moment, so it neither flickers nor nags.
/// Calibrated on real recordings at 1/500 s: a 2 px limit flagged a third of a 20-minute scan
/// whose frames measured sharp; 3 px flags about 16 % of the same frames.
struct MotionGuard: Equatable, Sendable {
    /// Blur allowed, in pixels of the 4K image.
    static let limit: Float = 3
    /// Below this the ring may go again.
    static let release: Float = 2.4
    /// The blur has to stay above the limit this long, in seconds.
    static let showAfter: TimeInterval = 0.5
    /// … and below the release this long.
    static let hideAfter: TimeInterval = 0.2

    private(set) var isShowing = false
    private var aboveSince: TimeInterval?
    private var belowSince: TimeInterval?

    mutating func update(blur: Float, at time: TimeInterval) -> Bool {
        aboveSince = blur > Self.limit ? aboveSince ?? time : nil
        belowSince = blur < Self.release ? belowSince ?? time : nil
        if !isShowing, let aboveSince, time - aboveSince >= Self.showAfter {
            isShowing = true
        } else if isShowing, let belowSince, time - belowSince >= Self.hideAfter {
            isShowing = false
        }
        return isShowing
    }

    mutating func reset() {
        self = MotionGuard()
    }
}
