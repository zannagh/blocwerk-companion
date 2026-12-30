import CoreGraphics

/// How high the panel over the map stands: about half, or over the map. Let go near its head's height it closes.
enum GymMapLevel: CaseIterable, Sendable {
    case low, half, full

    /// `head` is the height of the panel's head, which grows with large text; `content` that of what stands under it, where
    /// half is to be only as high as that (a boulder's buttons).
    func height(stage: CGFloat, head: CGFloat, content: CGFloat? = nil) -> CGFloat {
        let low = max(74, head)
        return switch self {
        case .low: low
        // However tall the head: the map stays in sight.
        case .half: min(max(low, content.map { head + $0 } ?? min(stage * 0.56, 420).rounded()), max(low, stage - 8))
        case .full: max(low, stage - 8)
        }
    }

    /// Where a drag ends: the step nearest to its height; one further when a drag of some length would fall back.
    func snapped(ended: CGFloat, went: CGFloat, stage: CGFloat, head: CGFloat, content: CGFloat? = nil) -> GymMapLevel {
        let all = Self.allCases
        let off = { (level: GymMapLevel) in abs(level.height(stage: stage, head: head, content: content) - ended) }
        let nearest = all.min { off($0) < off($1) }!
        if nearest != self || abs(went) <= 40 {
            return nearest
        }
        return all[max(0, min(all.count - 1, all.firstIndex(of: self)! + (went > 0 ? 1 : -1)))]
    }
}
