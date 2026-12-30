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
    /// The direction a climber pulls on it and a pinch's axis, as offsets from the centre; nil while nobody said one, and
    /// from an instance before contract 1.12.
    var pull: DocumentPoint? = nil
    var squeeze: DocumentPoint? = nil
}
