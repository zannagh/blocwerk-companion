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
    /// The check marks on it: see `checks(for:)`.
    var checks = 0
    /// Only climbers call it what the map is filtered to, not the gym.
    var isPale = false

    /// Two for a flash, one for a send, none for an attempt or nothing.
    static func checks(for best: AscentType?) -> Int {
        switch best {
        case .flash: 2
        case .send: 1
        case .attempt, nil: 0
        }
    }

    static func isPale(for like: SectionTag?, on tags: SectionTags?) -> Bool {
        like.map { tags?.namedByGym($0) != true } ?? false
    }

    /// How much of its colour a dot keeps; pale wins over done.
    var share: Double {
        isPale ? 0.4 : checks > 0 ? 0.6 : 1
    }

    /// The fill of a dot that is done or pale: `share` of its 0xRRGGBB and the rest of the floor's.
    static func dimmed(_ fill: UInt32, on floor: UInt32, share: Double = 0.6) -> UInt32 {
        [16, 8, 0].reduce(0) { mixed, shift in
            let part = Double((fill >> shift) & 0xFF) * share + Double((floor >> shift) & 0xFF) * (1 - share)
            return mixed | UInt32(part.rounded()) << shift
        }
    }

    /// Points per unit of the floor up to which a dot is as small as it gets.
    static let smallUpTo: CGFloat = 10
    static let smallest: CGFloat = 2.75
    static let largest: CGFloat = 13
    /// The radius from which a dot keeps its check marks and a pale one its dashed rim.
    static let worded: CGFloat = 7

    /// The size of a dot that shows (see `shown`): 2.75 up to 10 points per unit, smoothly to 13 at 21. The chosen section's dots and
    /// those of a filtered floor are at least 7. `isLarge` is a map that only ever shows 13.
    static func radius(scale: CGFloat, isLarge: Bool = false, isChosen: Bool = false) -> CGFloat {
        if isLarge {
            return largest
        }
        let t = min(1, max(0, (scale - smallUpTo) / (largeFrom - smallUpTo)))
        let radius = smallest + (largest - smallest) * t * t * (3 - 2 * t)
        return isChosen ? max(worded, radius) : radius
    }

    /// Whether the grade shows on the dot.
    static func showsGrade(scale: CGFloat, isLarge: Bool = false) -> Bool {
        isLarge || scale >= largeFrom
    }

    /// A boulder's dot; none without a place inside its section's `ring`. `grade` is in the reader's scale.
    static func hung(
        _ id: UUID, in sectionId: UUID, at place: GymMapPoint?, inside ring: [CGPoint], holdColor: String?, grade: String?,
        best: AscentType? = nil, isPale: Bool = false
    ) -> GymMapDot? {
        guard let at = place?.cg, GymMapGeometry.contains(ring, at) else {
            return nil
        }
        let several = holdColor == SectionColor.several
        return GymMapDot(
            id: id, sectionId: sectionId, at: at,
            colors: several ? ["red", "yellow", "green", "blue"] : [holdColor ?? ""], grade: grade,
            checks: checks(for: best), isPale: isPale)
    }

    /// The ones a tap can mean: all of them once zoomed in or filtered (a filtered floor is given its matches only),
    /// else the open section's. Elsewhere a tap opens the section under it, never a tiny dot.
    static func tappable(_ dots: [GymMapDot], scale: CGFloat, open: UUID?, isFiltered: Bool) -> [GymMapDot] {
        dots.filter { scale >= largeFrom || isFiltered || $0.sectionId == open }
    }

    /// Times the scale of the whole floor: from here the tiny dots show.
    static let marksFrom: CGFloat = 1.15

    /// The ones that are drawn. The whole floor has the sections' names alone, and only dots that can be tapped; the tiny
    /// ones come with zooming in, as on the web (docs/gym-map-density.md there).
    static func shown(in picture: GymMapPicture, scale: CGFloat) -> [GymMapDot] {
        if picture.hasLargeDots || picture.wholeScale <= 0 || scale > picture.wholeScale * marksFrom {
            return picture.dots
        }
        return tappable(picture.dots, scale: scale, open: picture.open, isFiltered: picture.isFiltered)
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
