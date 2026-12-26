import CoreGraphics
import Foundation

/// One floor in its own units: x to the right, y down, 0,0 at the top left.
struct GymMapFloor: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let width: Double
    let height: Double
    let outline: [GymMapPoint]?
    let walls: [GymMapWall]
    let sections: [GymMapArea]
    let labels: [GymMapLabel]

    /// Whether there is anything to draw of it.
    var isDrawn: Bool {
        outline != nil || sections.contains { $0.points != nil }
    }

    /// What "the whole floor" shows.
    var bounds: CGRect {
        outline.map { GymMapGeometry.box($0.map(\.cg)) } ?? CGRect(x: 0, y: 0, width: width, height: height)
    }
}
