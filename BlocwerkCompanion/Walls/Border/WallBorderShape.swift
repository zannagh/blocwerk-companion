import Foundation

/// The border as the outline tools know it: one hold in the middle of the photo whose outline, with corners, is the line.
enum WallBorderShape {
    /// The most points the instance takes.
    static let maxPoints = 200
    /// The web's starting line.
    static let start = [
        (0.05, 0.05), (0.35, 0.03), (0.65, 0.03), (0.95, 0.05), (0.95, 0.60), (0.85, 0.95), (0.15, 0.95), (0.05, 0.60),
    ].map { DocumentPoint(dx: $0.0, dy: $0.1) }
    /// A colour of its own, so that the line is not marked as a hold without one.
    static let colour = "yellow"
    private static let centre = 0.5
    private static let holdId = UUID()

    /// The line's points as offsets from the middle of the photo.
    static func outline(_ points: [DocumentPoint]) -> HoldShape {
        HoldShape(corners: offsets(points))
    }

    /// The saved border as the editor reads it; no hold without a border.
    static func holds(_ points: [DocumentPoint]) -> [PanelHold] {
        guard !points.isEmpty else {
            return []
        }
        return [
            PanelHold(
                id: holdId, x: centre, y: centre, radius: 0.02, shapePoints: offsets(points), color: colour,
                hasProposedColor: false, category: "Hand", material: nil, handType: nil, isOnKickboard: false,
                needsReview: false, isVirtual: false),
        ]
    }

    /// The line to send, kept on the photo: the outline tools allow a little beyond its edge.
    static func points(_ hold: EditedHold) -> [DocumentPoint] {
        (hold.shapePoints ?? []).map { point in
            DocumentPoint(dx: min(max(hold.x + point.dx, 0), 1), dy: min(max(hold.y + point.dy, 0), 1))
        }
    }

    private static func offsets(_ points: [DocumentPoint]) -> [DocumentPoint] {
        points.map { DocumentPoint(dx: $0.dx - centre, dy: $0.dy - centre) }
    }
}
