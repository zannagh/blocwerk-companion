import SwiftUI

/// The web's long-press magnifier: a 140 pt circle above the finger showing the photo around the pressed point,
/// magnified, with the boulder's holds baked in on a boulder (the wall view's lens is the photo alone).
struct PanelLens: View {
    let image: UIImage
    let point: PanelLensPoint
    /// The photo's size on screen, which the magnification is relative to.
    let shown: CGSize
    let holds: [HoldsDocumentHold]
    let roles: [UUID: HoldRole]?
    let bounds: CGSize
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

    /// Above the finger; below it when that would leave the viewer's top, and kept inside it sideways.
    static func center(for finger: CGPoint, in bounds: CGSize) -> CGPoint {
        let half = size / 2
        let x = min(max(finger.x, half + 4), max(bounds.width - half - 4, half + 4))
        let above = finger.y - 24 - half
        let flipped = above - half >= 0 ? above : finger.y + 24 + half
        let y = min(max(flipped, half), max(bounds.height - half, half))
        return CGPoint(x: x, y: y)
    }
}
