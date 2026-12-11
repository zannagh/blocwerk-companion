import Foundation

/// One labelled hold of a training photo, as the app edits it. `detected` and `volumeHint` are the instance's and
/// never sent back as changes.
struct TrainingLabelHold: Codable, Hashable, Identifiable, Sendable {
    let id: UUID
    var x: Double
    var y: Double
    /// Radius in photo widths.
    var radius: Double
    /// The outline as offsets from the centre; nil for a circle.
    var shape: [DocumentPoint]?
    var color: String?
    /// `Hand` or `Foot`.
    var category: String
    var material: String?
    var handType: String?
    var onKickboard: Bool
    var name: String?
    var detected: Bool = false
    var volumeHint: Bool = false

    /// A hold a person adds: a circle where they tapped.
    static func added(x: Double, y: Double) -> TrainingLabelHold {
        TrainingLabelHold(
            id: UUID(), x: min(max(x, 0), 1), y: min(max(y, 0), 1), radius: 0.02, shape: nil, color: nil, category: "Hand",
            material: nil, handType: nil, onKickboard: false, name: nil)
    }

    /// Whether the spot is on the hold (its circle, a little wider to be easy to tap).
    func contains(x px: Double, y py: Double, slack: Double = 1.2) -> Bool {
        let reach = max(radius, shape.map { points in points.map { max(abs($0.dx), abs($0.dy)) }.max() ?? 0 } ?? 0) * slack
        return abs(px - x) <= reach && abs(py - y) <= reach
    }
}
