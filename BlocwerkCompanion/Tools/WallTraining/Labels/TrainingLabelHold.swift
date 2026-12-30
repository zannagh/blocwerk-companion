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

/// A save names both arrows, also as null: left out, the instance keeps what it has, so that a removed one would stay.
/// An older instance skips the keys. Kept beside the struct: keys in another file break the compiler's code
/// generation for the synthesized decoding.
extension TrainingLabelHold {
    private enum CodingKeys: String, CodingKey {
        case id, x, y, radius, shape, color, category, material, handType, onKickboard, name, detected, volumeHint, pull, squeeze
    }

    func encode(to encoder: any Encoder) throws {
        var values = encoder.container(keyedBy: CodingKeys.self)
        try values.encode(id, forKey: .id)
        try values.encode(x, forKey: .x)
        try values.encode(y, forKey: .y)
        try values.encode(radius, forKey: .radius)
        try values.encodeIfPresent(shape, forKey: .shape)
        try values.encodeIfPresent(color, forKey: .color)
        try values.encode(category, forKey: .category)
        try values.encodeIfPresent(material, forKey: .material)
        try values.encodeIfPresent(handType, forKey: .handType)
        try values.encode(onKickboard, forKey: .onKickboard)
        try values.encodeIfPresent(name, forKey: .name)
        try values.encode(detected, forKey: .detected)
        try values.encode(volumeHint, forKey: .volumeHint)
        try values.encode(pull, forKey: .pull)
        try values.encode(squeeze, forKey: .squeeze)
    }
}
