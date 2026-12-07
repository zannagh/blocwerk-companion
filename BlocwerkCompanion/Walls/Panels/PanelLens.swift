import SwiftUI

/// The web's long-press magnifier: a 140 pt circle above (or below) the finger showing the photo around the pressed point,
/// magnified, with the boulder's holds baked in on a boulder (the wall view's lens is the photo alone).
struct PanelLens: View {
    let image: UIImage
    let point: PanelLensPoint
    /// The photo's size on screen, which the magnification is relative to.
    let shown: CGSize
    let holds: [HoldsDocumentHold]
    let roles: [UUID: HoldRole]?
    let bounds: CGRect
    /// The magnifier dial from Profile > App (the web's "Zoom lens magnification").
    var dial = AppSettings.defaultLensDial
    /// Off once the 3D picture, which draws the marks itself, has faded in over the photo.
    var showsMarks = true

    static let size: CGFloat = 140
    /// The white ring around it; the 3D picture lies inside it.
    static let ring: CGFloat = 3

    var body: some View {
        let magnified = CGSize(width: shown.width * scale, height: shown.height * scale)
        ZStack(alignment: .topLeading) {
            Image(uiImage: image).resizable()
                .frame(width: magnified.width, height: magnified.height)
            if let roles, showsMarks {
                HoldOverlay(holds: holds, roles: roles, drawsEveryHold: false)
                    .frame(width: magnified.width, height: magnified.height)
            }
        }
        .offset(
            x: Self.size / 2 - point.fraction.x * magnified.width,
            y: Self.size / 2 - point.fraction.y * magnified.height)
        .frame(width: Self.size, height: Self.size, alignment: .topLeading)
        .clipShape(.circle)
        .overlay { Circle().strokeBorder(.white, lineWidth: Self.ring) }
        .bwShadow(.md)
        .position(Self.center(for: point.location, in: bounds))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var scale: CGFloat {
        Self.scale(dial: dial, pixelWidth: image.size.width * image.scale, shownWidth: shown.width)
    }

    /// A quarter of the dial times the photo's own pixels per point on screen, as the web does (dial 2, the default,
    /// is half), never below 1.5× or above 24×.
    static func scale(dial: Int, pixelWidth: CGFloat, shownWidth: CGFloat) -> CGFloat {
        min(max(CGFloat(dial) * 0.25 * pixelWidth / max(shownWidth, 1), 1.5), 24)
    }

    /// As the web's `updateLens`: 24 pt above the finger, 24 pt below it when that would leave the top of the visible
    /// area, and kept inside it sideways. `visible` is the part of the screen the lens may use, so it may overflow the
    /// photo.
    static func center(for finger: CGPoint, in visible: CGRect) -> CGPoint {
        let half = size / 2
        let x = min(max(finger.x, visible.minX + half + 4), max(visible.maxX - half - 4, visible.minX + half + 4))
        let above = finger.y - 24 - size
        let top = above < visible.minY + 4 ? finger.y + 24 : above
        return CGPoint(x: x, y: top + half)
    }
}
