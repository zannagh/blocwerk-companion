import CoreGraphics
import Foundation

/// A boulder's dot on a floor, as the website's `gym-map-dots.js`.
struct GymMapDot: Equatable, Identifiable, Sendable {
    /// Points per unit of the floor from which every dot shows, large and with its grade.
    static let largeFrom: CGFloat = 21

    let id: UUID
    let sectionId: UUID
    let at: CGPoint
    /// Keys of `HoldPalette`; more than one for a boulder of several colours.
    let colors: [String]
    let grade: String?

    static func radius(scale: CGFloat, isLarge: Bool = false) -> CGFloat {
        isLarge || scale >= largeFrom ? 13 : 7
    }

    /// A boulder's dot; none without a place inside its section's `ring`. `grade` is in the reader's scale.
    static func hung(
        _ id: UUID, in sectionId: UUID, at place: GymMapPoint?, inside ring: [CGPoint], holdColor: String?, grade: String?
    ) -> GymMapDot? {
        guard let at = place?.cg, GymMapGeometry.contains(ring, at) else {
            return nil
        }
        let several = holdColor == SectionColor.several
        return GymMapDot(
            id: id, sectionId: sectionId, at: at,
            colors: several ? ["red", "yellow", "green", "blue"] : [holdColor ?? ""], grade: grade)
    }

    /// All of them once zoomed in or filtered (a filtered floor is given its matches only), else the open section's.
    static func shown(_ dots: [GymMapDot], scale: CGFloat, open: UUID?, isFiltered: Bool) -> [GymMapDot] {
        dots.filter { scale >= largeFrom || isFiltered || $0.sectionId == open }
    }

    /// The dot nearest to a point of the screen, if one is within reach.
    static func nearest(_ dots: [GymMapDot], to p: CGPoint, in viewport: GymMapViewport, reach: CGFloat = 22) -> GymMapDot? {
        func off(_ dot: GymMapDot) -> CGFloat {
            let at = viewport.screen(dot.at)
            return hypot(at.x - p.x, at.y - p.y)
        }
        return dots.filter { off($0) <= reach }.min { off($0) < off($1) }
    }

    /// Whether white letters stand out more than dark ones on a 0xRRGGBB.
    static func takesWhiteLetters(on hex: UInt32) -> Bool {
        let parts = [16, 8, 0].map { Double((hex >> $0) & 0xFF) / 255 }
            .map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        let light = 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
        return 1.05 / (light + 0.05) >= (light + 0.05) / 0.057
    }
}
