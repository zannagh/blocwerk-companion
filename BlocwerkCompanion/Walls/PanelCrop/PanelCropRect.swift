import Foundation

/// A crop rectangle, relative to the photo as shown now (every side 0..1).
struct PanelCropRect: Codable, Equatable, Sendable {
    var left: Double
    var top: Double
    var width: Double
    var height: Double

    static let full = PanelCropRect(left: 0, top: 0, width: 1, height: 1)
    /// A crop keeps at least a tenth of each side.
    static let minSide = 0.1

    var isFull: Bool {
        left <= 1e-4 && top <= 1e-4 && left + width >= 1 - 1e-4 && top + height >= 1 - 1e-4
    }

    /// Whether a spot (0..1 of the photo) lies inside.
    func contains(x: Double, y: Double) -> Bool {
        x >= left && x <= left + width && y >= top && y <= top + height
    }
}
