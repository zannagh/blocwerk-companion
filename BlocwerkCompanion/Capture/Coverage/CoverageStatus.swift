/// The colour a surfel is drawn in.
enum CoverageStatus: Int, CaseIterable, Comparable, Sendable {
    /// Not seen.
    case red
    /// Seen from one direction only, not straight on.
    case orange
    /// Seen straight on or from several directions, but missing a direction or detail.
    case yellow
    /// Straight on, from two other directions, sharp enough, and from below if it faces down.
    case green

    static func < (lhs: CoverageStatus, rhs: CoverageStatus) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}
