import CoreGraphics

/// How high the panel over the map stands: its head only, about half, or over the map. As `gym-map-sheet.js`.
enum GymMapLevel: CaseIterable, Sendable {
    case low, half, full

    /// `head` is the height of the panel's head, which grows with large text.
    func height(stage: CGFloat, head: CGFloat) -> CGFloat {
        let low = max(74, head)
        return switch self {
        case .low: low
        // Something of the body shows under a tall head too.
        case .half: min(max(low + 160, min(stage * 0.56, 420).rounded()), max(low, stage - 8))
        case .full: max(low, stage - 8)
        }
    }

    var next: GymMapLevel {
        Self.allCases[(Self.allCases.firstIndex(of: self)! + 1) % Self.allCases.count]
    }

    /// Where a drag ends: the step nearest to its height; one further when a drag of some length would fall back.
    func snapped(ended: CGFloat, went: CGFloat, stage: CGFloat, head: CGFloat) -> GymMapLevel {
        let all = Self.allCases
        let nearest = all.min { abs($0.height(stage: stage, head: head) - ended) < abs($1.height(stage: stage, head: head) - ended) }!
        if nearest != self || abs(went) <= 40 {
            return nearest
        }
        return all[max(0, min(all.count - 1, all.firstIndex(of: self)! + (went > 0 ? 1 : -1)))]
    }
}
