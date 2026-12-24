import CoreGraphics
import Foundation

/// When the magnifier shows while an outline is edited: only when the finger rests for a moment or moves slowly, which
/// is when more precision is wanted; coarse, fast strokes work without it. Two limits, so it does not flicker between
/// them. Speeds are in points on the screen, whatever the zoom.
///
/// A resting finger sends no events, so besides `moved` the rule wants `tick` from a clock while the finger is down.
struct PrecisionLens {
    /// All that can be tuned.
    struct Limits: Equatable {
        /// Slower than this, in points per second, for `showAfter`: the magnifier shows.
        var slow: CGFloat = 60
        var showAfter: TimeInterval = 0.15
        /// Faster than this for `hideAfter`: it goes. Between the two nothing changes.
        var fast: CGFloat = 250
        var hideAfter: TimeInterval = 0.08
        /// The speed is the finger's way over this last stretch of time.
        var window: TimeInterval = 0.1
        /// Fading in and out.
        var fade: TimeInterval = 0.12
    }

    let limits: Limits
    private(set) var isShown = false
    private var samples: [(at: TimeInterval, point: CGPoint)] = []
    private var slowSince: TimeInterval?
    private var fastSince: TimeInterval?

    init(limits: Limits = Limits()) {
        self.limits = limits
    }

    /// The finger came down.
    mutating func began(at point: CGPoint, time: TimeInterval) {
        self = PrecisionLens(limits: limits)
        samples = [(time, point)]
        slowSince = time
    }

    mutating func moved(to point: CGPoint, time: TimeInterval) {
        guard !samples.isEmpty else {
            return
        }
        samples.append((time, point))
        judge(at: time)
    }

    /// Time went by; the finger is where it was.
    mutating func tick(time: TimeInterval) {
        guard let last = samples.last else {
            return
        }
        moved(to: last.point, time: time)
    }

    /// The finger is up, a second one came, or the gesture was taken away.
    mutating func ended() {
        self = PrecisionLens(limits: limits)
    }

    private mutating func judge(at time: TimeInterval) {
        // One sample from before the window stays: it is where the stretch began.
        while samples.count > 2, samples[1].at <= time - limits.window {
            samples.removeFirst()
        }
        let speed = speed(at: time)
        slowSince = speed < limits.slow ? slowSince ?? time : nil
        fastSince = speed > limits.fast ? fastSince ?? time : nil
        if let slowSince, time - slowSince >= limits.showAfter - 1e-6 {
            isShown = true
        } else if let fastSince, time - fastSince >= limits.hideAfter - 1e-6 {
            isShown = false
        }
    }

    /// The length of the finger's way in the window, not just from end to end: rubbing to and fro is fast too.
    private func speed(at time: TimeInterval) -> CGFloat {
        let from = time - limits.window
        var way: CGFloat = 0
        for (a, b) in zip(samples, samples.dropFirst()) where b.at > from {
            let share = b.at > a.at ? min(1, (b.at - from) / (b.at - a.at)) : 1
            way += hypot(b.point.x - a.point.x, b.point.y - a.point.y) * share
        }
        return way / limits.window
    }
}
