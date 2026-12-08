import CoreGraphics

/// A corner of the crop box.
enum PanelCropCorner: CaseIterable, Sendable {
    case topLeft, topRight, bottomLeft, bottomRight

    var movesLeft: Bool {
        self == .topLeft || self == .bottomLeft
    }

    var movesTop: Bool {
        self == .topLeft || self == .topRight
    }

    func point(in box: CGRect) -> CGPoint {
        CGPoint(x: movesLeft ? box.minX : box.maxX, y: movesTop ? box.minY : box.maxY)
    }

    /// Swipe up to grow the crop towards this corner's sides, down to shrink it.
    var label: String {
        switch self {
        case .topLeft: "Top left corner of the crop"
        case .topRight: "Top right corner of the crop"
        case .bottomLeft: "Bottom left corner of the crop"
        case .bottomRight: "Bottom right corner of the crop"
        }
    }
}
