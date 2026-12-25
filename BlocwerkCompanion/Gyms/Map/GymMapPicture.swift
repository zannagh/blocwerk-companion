import CoreGraphics
import Foundation

/// Everything the canvas draws of one floor.
struct GymMapPicture: Equatable, Sendable {
    let floorId: UUID
    let outline: [CGPoint]?
    let walls: [[CGPoint]]
    let labels: [GymMapLabel]
    let patches: [GymMapPatch]
    let dots: [GymMapDot]
    var open: UUID?
    var isFiltered = false
}
