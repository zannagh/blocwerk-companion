import Foundation

/// A changed hold's whole new state. Colour, category, kickboard, material and hand type are written as sent (null
/// clears); the outline and the name are left out, so the instance keeps them.
struct PanelHoldUpdate: Encodable, Equatable, Sendable {
    let id: UUID
    let x: Double
    let y: Double
    let radius: Double
    let color: String?
    let colorStillProposed: Bool
    let category: String
    let isOnKickboard: Bool
    let material: String?
    let handType: String?

    private enum CodingKeys: String, CodingKey {
        case id, x, y, radius, color, colorStillProposed, category, isOnKickboard, material, handType
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(WallPaths.id(id), forKey: .id)
        try c.encode(x, forKey: .x)
        try c.encode(y, forKey: .y)
        try c.encode(radius, forKey: .radius)
        try c.encode(color, forKey: .color)
        try c.encode(colorStillProposed, forKey: .colorStillProposed)
        try c.encode(category, forKey: .category)
        try c.encode(isOnKickboard, forKey: .isOnKickboard)
        try c.encode(material, forKey: .material)
        try c.encode(handType, forKey: .handType)
    }
}
