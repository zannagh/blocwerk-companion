/// The colour a part of the overlay mesh is drawn in.
enum OverlayTone: Hashable, Sendable {
    /// The detected wall before recording: one quiet tint, so the climber sees what counts.
    case wall
    /// While recording: the coverage colour.
    case coverage(CoverageStatus)

    /// Every tone, in drawing order.
    static let all: [OverlayTone] = [.wall] + CoverageStatus.allCases.map { .coverage($0) }
}
