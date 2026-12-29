import CoreGraphics

/// The wall's border as far as the editor shows it; it is drawn on a page of its own.
extension HoldEditorSession {
    /// The fewest points that close a line.
    private static let closingPoints = 3

    /// The line is on one photo of the wall only.
    func know(_ border: WallBorder) {
        let isHere = border.panelId == model.panelId && border.points.count >= Self.closingPoints
        borderLine = isHere ? border.points.map { CGPoint(x: $0.dx, y: $0.dy) } : []
        mayEditBorder = border.canEdit
    }

    var shownBorder: [CGPoint] {
        layers.border ? borderLine : []
    }
}
