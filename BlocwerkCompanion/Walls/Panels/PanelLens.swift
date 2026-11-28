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

    static let size: CGFloat = 140

    var body: some View {
        let magnified = CGSize(width: shown.width * scale, height: shown.height * scale)
        ZStack(alignment: .topLeading) {
            Image(uiImage: image).resizable()
                .frame(width: magnified.width, height: magnified.height)
            if let roles {
                HoldOverlay(holds: holds, roles: roles, drawsEveryHold: false)
                    .frame(width: magnified.width, height: magnified.height)
            }
        }
        .offset(
            x: Self.size / 2 - point.fraction.x * magnified.width,
            y: Self.size / 2 - point.fraction.y * magnified.height)
        .frame(width: Self.size, height: Self.size, alignment: .topLeading)
        .clipShape(.circle)
        .overlay { Circle().strokeBorder(.white, lineWidth: 3) }
        .bwShadow(.md)
        .position(Self.center(for: point.location, in: bounds))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// Half the photo's own pixels per point on screen, as the web's default dial, but never below 2.5×.
    private var scale: CGFloat {
        min(max(0.5 * image.size.width * image.scale / max(shown.width, 1), 2.5), 8)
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
