import CoreGraphics

/// Lines that stand together as measured: in a pill of their own, or bare.
struct GymMapTextGroup: Equatable, Sendable {
    static let padX: CGFloat = 7
    static let padY: CGFloat = 3
    /// Between two pills.
    static let gap: CGFloat = 2

    let lines: [GymMapText]
    let isPill: Bool
    let width: CGFloat
    let height: CGFloat

    /// What the groups cover together, one under the other.
    static func size(of groups: [GymMapTextGroup]) -> CGSize {
        CGSize(
            width: groups.map(\.width).max() ?? 0,
            height: groups.reduce(0) { $0 + $1.height } + gap * CGFloat(max(0, groups.count - 1)))
    }
}
