import CoreGraphics
import Foundation

/// A press on the panel photo on its way to the magnifier: where it started and is now, whether it moved too far
/// to be a press, and the lens once it shows.
struct PanelPress {
    /// The photo's frame in the viewer's space.
    var content = CGRect.zero
    var armedAt: Date?
    private(set) var location = CGPoint.zero
    private(set) var cancelled = false
    private(set) var lens: PanelLensPoint?
    /// The last press that ended was a tap: short, still and without the lens.
    private(set) var endedAsTap = false
    /// Two fingers pulled the photo during this touch. It stays set after the pull and the press have ended, until the
    /// next press begins: the other finger may lift later, and its way is no swipe.
    private(set) var wasPulled = false

    /// The slop before the lens shows, as the web's `LENS_SLOP`.
    static let slop: CGFloat = 8
    /// Longer than this and it was a long press, as the web's `TAP_MS`.
    static let tapTime: TimeInterval = 0.5

    init(content: CGRect = .zero) {
        self.content = content
    }

    /// The lens at a point of the photo given as fractions (debug screenshots).
    mutating func show(at fraction: CGPoint) {
        let point = CGPoint(x: content.minX + fraction.x * content.width, y: content.minY + fraction.y * content.height)
        location = point
        lens = lensPoint(at: point)
    }

    mutating func track(_ point: CGPoint, from start: CGPoint) {
        location = point
        if lens == nil, hypot(point.x - start.x, point.y - start.y) > Self.slop {
            cancelled = true
        }
        if lens != nil {
            lens = lensPoint(at: point)
        }
    }

    /// A finger came down; `isPulled` when that is during a pull.
    mutating func begin(at time: Date, isPulled: Bool) {
        armedAt = time
        wasPulled = isPulled
    }

    mutating func pulled() {
        wasPulled = true
    }

    /// Shows the lens if this is still the same press and it stayed put.
    mutating func arm(_ started: Date) {
        guard armedAt == started, !cancelled, content.width > 0 else {
            return
        }
        lens = lensPoint(at: location)
    }

    /// The finger is up: ready for the next press.
    func ended(at now: Date) -> PanelPress {
        var next = PanelPress(content: content)
        next.endedAsTap = isTap(at: now)
        next.wasPulled = wasPulled
        return next
    }

    /// Whether the press is a tap: the one under way, or the last one when it has ended already.
    func isTap(at now: Date) -> Bool {
        guard let armedAt else {
            return endedAsTap
        }
        return !cancelled && lens == nil && now.timeIntervalSince(armedAt) <= Self.tapTime
    }

    func lensPoint(at point: CGPoint) -> PanelLensPoint {
        let x = (point.x - content.minX) / max(content.width, 1)
        let y = (point.y - content.minY) / max(content.height, 1)
        return PanelLensPoint(fraction: CGPoint(x: min(max(x, 0), 1), y: min(max(y, 0), 1)), location: point)
    }
}
