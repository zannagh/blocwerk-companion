import SwiftUI

/// One hold of a panel photo as the look-over reads it (`GET …/look-over/holds?panelId=`).
struct LookOverPanelHold: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    /// Centre across and down the photo, 0..1.
    var x: Double
    var y: Double
    /// Radius in the photo's long sides.
    let radius: Double
    var color: String?
    /// The outline as offsets from the centre; nil for a circle.
    var shapePoints: [DocumentPoint]?
    var isVirtual = false
    /// The last update did not find it and nobody has confirmed it: not drawn, and never a target.
    var kept = false
    var stackedOn: UUID?

    private enum CodingKeys: String, CodingKey {
        case id, x, y, radius, color, shapePoints, isVirtual, kept, stackedOn
    }

    init(
        id: UUID = UUID(), x: Double, y: Double, radius: Double, color: String? = nil, shapePoints: [DocumentPoint]? = nil,
        kept: Bool = false, stackedOn: UUID? = nil
    ) {
        self.id = id
        self.x = x
        self.y = y
        self.radius = radius
        self.color = color
        self.shapePoints = shapePoints
        self.kept = kept
        self.stackedOn = stackedOn
    }

    init(from decoder: any Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        x = try c.decode(Double.self, forKey: .x)
        y = try c.decode(Double.self, forKey: .y)
        radius = try c.decode(Double.self, forKey: .radius)
        color = try c.decodeIfPresent(String.self, forKey: .color)
        shapePoints = try c.decodeIfPresent([DocumentPoint].self, forKey: .shapePoints)
        isVirtual = try c.decodeIfPresent(Bool.self, forKey: .isVirtual) ?? false
        kept = try c.decodeIfPresent(Bool.self, forKey: .kept) ?? false
        stackedOn = try c.decodeIfPresent(UUID.self, forKey: .stackedOn)
    }

    /// Its outline, or its circle (of the long side, as the instance measures it), on a photo of `size`.
    func path(in size: CGSize) -> Path {
        if let shapePoints, shapePoints.count >= 3 {
            return HoldOutline.path(x: x, y: y, radius: radius, shape: shapePoints, in: size)
        }
        let reach = radius * max(size.width, size.height)
        return Path(ellipseIn: CGRect(x: x * size.width - reach, y: y * size.height - reach, width: 2 * reach, height: 2 * reach))
    }

    /// The same hold somewhere else.
    func moved(x: Double, y: Double) -> LookOverPanelHold {
        var moved = self
        moved.x = x
        moved.y = y
        return moved
    }
}
