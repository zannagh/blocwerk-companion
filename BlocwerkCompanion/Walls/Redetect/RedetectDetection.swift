import CoreGraphics
import Foundation

/// One hold the detector saw, as a plan's cards name it by its index.
struct RedetectDetection: Decodable, Equatable, Sendable {
    let index: Int
    /// Centre across and down the panel photo, 0..1.
    let x: Double
    let y: Double
    /// Radius in photo widths.
    let radius: Double
    /// The outline as offsets from the centre; nil for a circle.
    let shapePoints: [DocumentPoint]?
}
