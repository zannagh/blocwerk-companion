import SwiftUI

/// The web's long-press magnifier: a circle of up to 140 pt beside the finger (`LensPlacement`: above it, else to the
/// side, always inside the photo) showing the photo around the pressed point, magnified, with the boulder's holds
/// baked in on a boulder (the wall view's lens is the photo alone).
struct PanelLens: View {
    let image: UIImage
    let point: PanelLensPoint
    /// The photo's size on screen, which the magnification is relative to.
    let shown: CGSize
    let holds: [HoldsDocumentHold]
    let roles: [UUID: HoldRole]?
    /// The image view's visible part, in the viewer's space: the lens stays inside it.
    let bounds: CGRect
    /// The magnifier dial from Profile > App (the web's "Zoom lens magnification").
    var dial = AppSettings.defaultLensDial
    /// Off once the 3D picture, which draws the marks itself, has faded in over the photo.
    var showsMarks = true

    static let size: CGFloat = 140
    /// The white ring around it; the 3D picture lies inside it.
    static let ring: CGFloat = 3

    var body: some View {
        if let placement = Self.placement(for: point.location, in: bounds) {
            lens(diameter: placement.diameter)
                .position(placement.center)
        }
    }

    private func lens(diameter: CGFloat) -> some View {
        let magnified = CGSize(width: shown.width * scale, height: shown.height * scale)
        return ZStack(alignment: .topLeading) {
            Image(uiImage: image).resizable()
                .frame(width: magnified.width, height: magnified.height)
            if let roles, showsMarks {
                HoldOverlay(holds: holds, roles: roles, drawsEveryHold: false)
                    .frame(width: magnified.width, height: magnified.height)
            }
        }
        .offset(
            x: diameter / 2 - point.fraction.x * magnified.width,
            y: diameter / 2 - point.fraction.y * magnified.height)
        .frame(width: diameter, height: diameter, alignment: .topLeading)
        .clipShape(.circle)
        .overlay { Circle().strokeBorder(.white, lineWidth: Self.ring) }
        .bwShadow(.md)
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

    /// Where the lens sits for the finger at `finger` over the image view's visible part `area`; nil when the view is
    /// too small for one.
    static func placement(for finger: CGPoint, in area: CGRect) -> LensPlacement? {
        LensPlacement.place(finger: finger, in: area, size: size)
    }
}
