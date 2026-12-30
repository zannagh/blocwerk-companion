import Foundation

/// A save names both arrows, also as null: left out, the instance keeps what it has, so that a removed one would stay.
/// An older instance skips the keys.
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
