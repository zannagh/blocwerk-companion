import Foundation

/// A hold the editor added; `clientId` is the app's own id for it, kept for a resend.
struct PanelHoldAdd: Encodable, Equatable, Sendable {
    let clientId: UUID
    let x: Double
    let y: Double
    let radius: Double
    let color: String?
    let category: String
    let shapePoints: [DocumentPoint]?
    let material: String?
    let handType: String?

    private enum CodingKeys: String, CodingKey {
        case clientId, x, y, radius, color, category, shapePoints, material, handType
    }

    func encode(to encoder: any Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(WallPaths.id(clientId), forKey: .clientId)
        try c.encode(x, forKey: .x)
        try c.encode(y, forKey: .y)
        try c.encode(radius, forKey: .radius)
        try c.encode(color, forKey: .color)
        try c.encode(category, forKey: .category)
        try c.encodeIfPresent(shapePoints, forKey: .shapePoints)
        try c.encode(material, forKey: .material)
        try c.encode(handType, forKey: .handType)
    }
}
