import Foundation

/// A hold the editor added; `clientId` is the app's own id for it, kept for a resend. An instance that
/// does not know the name, the kickboard, the base or a smooth outline's points on an added hold ignores them: the editor sees that in
/// the answer and sends them as an update.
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
    var name: String?
    var isOnKickboard = false
    var shapeControlPoints: [DocumentPoint]?
    var base = HoldBase.undecided

    private enum CodingKeys: String, CodingKey {
        case clientId, x, y, radius, color, category, shapePoints, material, handType, name, isOnKickboard, shapeControlPoints
        case stackedOnHoldId, unstack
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
        try c.encodeIfPresent(name, forKey: .name)
        if isOnKickboard {
            try c.encode(true, forKey: .isOnKickboard)
        }
        try c.encodeIfPresent(shapeControlPoints, forKey: .shapeControlPoints)
        try c.encodeIfPresent(base.holdId.map(WallPaths.id), forKey: .stackedOnHoldId)
        if base == .wall {
            try c.encode(true, forKey: .unstack)
        }
    }
}
