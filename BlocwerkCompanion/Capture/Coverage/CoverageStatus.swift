/// The colour a patch is drawn in.
enum CoverageStatus: Int, CaseIterable, Comparable, Sendable {
    /// Not seen.
    case red
    /// Seen once.
    case orange
    /// Seen more than once, but missing a frontal view, oblique views or views.
    case yellow
    /// Frontal, two oblique directions, four views, and from below if it faces down.
    case green

    static func < (lhs: CoverageStatus, rhs: CoverageStatus) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
