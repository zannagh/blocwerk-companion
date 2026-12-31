import CoreGraphics
import Foundation

/// A section as the published map draws it, with the floor it is on.
struct SectionSpot: Equatable, Sendable {
    /// Units of the floor shown around the section.
    static let margin: CGFloat = 1.6

    let floor: GymMapFloor
    let sectionId: UUID
    let ring: [CGPoint]

    /// Nil when no floor of the map has this section with points.
    static func find(_ sectionId: UUID, in map: GymMapDocument?) -> SectionSpot? {
        for floor in map?.floors ?? [] {
            if let points = floor.sections.first(where: { $0.id == sectionId })?.points, !points.isEmpty {
                return SectionSpot(floor: floor, sectionId: sectionId, ring: points.map(\.cg))
            }
        }
        return nil
    }

    /// What the picture is fitted to.
    var box: CGRect {
        GymMapGeometry.box(ring).insetBy(dx: -Self.margin, dy: -Self.margin)
    }

    /// The picture's height: by the box's shape, within limits that a wide page raises.
    func height(width: CGFloat, page: CGFloat) -> CGFloat {
        min(max(width * box.height / box.width, 110), Self.room(page: page))
    }

    /// The most a picture takes, and what a section's page gives it whatever its shape: the page holds this room
    /// before it has read the map.
    static func room(page: CGFloat) -> CGFloat {
        page >= 900 ? 300 : 220
    }
}
