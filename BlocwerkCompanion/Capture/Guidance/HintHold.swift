import Foundation

/// Keeps the hint on the screen long enough to act on. A different hint takes over only once
/// something other than the shown one has been asked for steadily for `settleSeconds` (then the
/// latest wins, so two alternating wishes cannot pin an old hint) and the shown one has stood for
/// `minimumSeconds`. Urgent hints (no wall, too close, long exposure) and a finished target
/// switch at once. The same hint with new words ("to your left" → "ahead", "now 1.6 m") keeps
/// its marker current but its text only every `minimumSeconds`. Scan 2's replay changed the
/// text 17 times a minute without it.
struct HintHold: Equatable, Sendable {
    static let minimumSeconds: TimeInterval = 4
    static let settleSeconds: TimeInterval = 1

    private(set) var hint: CaptureHint?
    private(set) var target: HintTarget?
    private var shownSince: TimeInterval?
    /// Since when this frame's hint has differed from the shown one, whatever it was.
    private var differentSince: TimeInterval?

    /// What a hint is about, without its direction: a stall and a target on the same part count
    /// as one.
    enum Key: Hashable, Sendable {
        case none
        case simple(String)
        case part(segment: Int, need: HintNeed)
    }

    /// - Parameters:
    ///   - wanted: the hint this frame asks for, and the part of the wall it points at.
    ///   - isShownDone: whether the shown target needs nothing more; asked only when switching.
    /// - Returns: the hint to show and its target.
    mutating func update(
        _ wanted: CaptureHint?, target wantedTarget: HintTarget?, at time: TimeInterval,
        isShownDone: () -> Bool = { false }
    ) -> (hint: CaptureHint?, target: HintTarget?) {
        let key = Self.key(wanted, wantedTarget)
        let held = shownSince.map { time - $0 >= Self.minimumSeconds } ?? true
        if key == Self.key(hint, target) {
            target = wantedTarget
            differentSince = nil
            if held, wanted != hint {
                hint = wanted
                shownSince = time
            }
            return (hint, target)
        }
        let settled = time - (differentSince ?? time) >= Self.settleSeconds
        differentSince = differentSince ?? time
        let shownTarget = target != nil && Self.isTarget(hint)
        if hint == nil || Self.isUrgent(wanted) || (Self.isUrgent(hint) && settled)
            || (held && settled) || (shownTarget && isShownDone()) {
            hint = wanted
            target = wantedTarget
            shownSince = time
            differentSince = nil
        }
        return (hint, target)
    }

    static func key(_ hint: CaptureHint?, _ target: HintTarget?) -> Key {
        guard let hint else {
            return .none
        }
        if isTarget(hint), let target {
            return .part(segment: target.segment, need: target.need)
        }
        return .simple(kind(of: hint))
    }

    /// The hint's case without its values: "Step back (now 1.6 m)" and "(now 1.7 m)" are one.
    static func kind(of hint: CaptureHint) -> String {
        if case .stage(let stage) = hint {
            return "stage." + (String(describing: stage).components(separatedBy: "(").first ?? "")
        }
        return String(describing: hint).components(separatedBy: "(").first ?? ""
    }

    static func isUrgent(_ hint: CaptureHint?) -> Bool {
        switch hint {
        case .pointAtWall, .stepBack, .longExposure: true
        default: false
        }
    }

    static func isTarget(_ hint: CaptureHint?) -> Bool {
        switch hint {
        case .target, .stall: true
        default: false
        }
    }
}
