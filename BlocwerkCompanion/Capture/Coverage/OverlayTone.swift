/// The colour a part of the overlay mesh is drawn in.
enum OverlayTone: Hashable, Sendable {
    /// The detected wall before recording: one quiet tint, so the climber sees what counts.
    case wall
    /// The far pass: the wall's outline as it is found, in a neutral tint (never a coverage
    /// colour, so far views never look done).
    case outline
    /// While recording: the coverage colour.
    case coverage(CoverageStatus)

    /// Every tone, in drawing order.
    static let all: [OverlayTone] = [.wall, .outline] + CoverageStatus.allCases.map { .coverage($0) }
}
