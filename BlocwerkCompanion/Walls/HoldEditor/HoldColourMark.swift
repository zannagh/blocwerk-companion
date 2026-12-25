import SwiftUI
import UIKit

/// The quiet mark on a hold whose colour is not settled, as the web's editor has it: a "?" on its upper right for a
/// proposed colour, a dot on its outline's upper left for none. The same size on the screen at every zoom.
struct HoldColourMark: Equatable {
    static let badgeSize: CGFloat = 12
    static let dotSize: CGFloat = 7

    let holdId: UUID
    /// The proposed colour the "?" stands on; nil for the dot of a hold without a colour.
    let proposed: String?
    /// The hold's shorter side on the screen.
    let side: CGFloat
    let frame: CGRect

    /// The marks of these holds on a photo lying at `photo`; see `HoldHighlightDrawing.apart` for those left out.
    static func placed(_ holds: [EditedHold], on photo: CGRect) -> [HoldColourMark] {
        HoldHighlightDrawing.apart(holds.compactMap { HoldColourMark($0, on: photo) }, side: \.side, box: \.frame)
    }

    private init?(_ hold: EditedHold, on photo: CGRect) {
        // A virtual hold is not in the photo, so no colour was read from it.
        guard hold.isUncoloured || (hold.colorStillProposed && !hold.isVirtual) else {
            return nil
        }
        let box = HoldOutline.path(hold, in: photo.size).boundingRect.offsetBy(dx: photo.minX, dy: photo.minY)
        holdId = hold.id
        proposed = hold.isUncoloured ? nil : hold.color
        side = min(box.width, box.height)
        frame = proposed == nil ? Self.dotFrame(hold, on: photo) : HoldHighlightMark.upperRight(of: box, size: Self.badgeSize)
    }

    /// Where the outline is crossed on the way to the upper left, worked out in the photo's fractions as the web does.
    private static func dotFrame(_ hold: EditedHold, on photo: CGRect) -> CGRect {
        let way = -(0.5).squareRoot()
        let reach = HoldOutlineReach.along(
            hold.shapePoints?.map { CGPoint(x: $0.dx, y: $0.dy) }, half: CGSize(width: hold.radius, height: hold.radius),
            isFoot: hold.isFoot, ux: way, uy: way)
        let centre = CGPoint(
            x: photo.minX + (hold.x + way * reach) * photo.width, y: photo.minY + (hold.y + way * reach) * photo.height)
        return CGRect(x: centre.x - dotSize / 2, y: centre.y - dotSize / 2, width: dotSize, height: dotSize)
    }

    /// The marks as pictures, one for each colour and one for the dot: hundreds of them are drawn in one redraw, and
    /// stroking each anew would take several times as long as the holds' outlines.
    @MainActor private static var pictures: [String?: UIImage] = [:]
    /// Around the frame, for the half of a line that lies outside it.
    private static let pad: CGFloat = 1

    /// Into the current graphics context.
    @MainActor func draw() {
        let picture = Self.pictures[proposed] ?? Self.picture(proposed)
        Self.pictures[proposed] = picture
        picture.draw(in: frame.insetBy(dx: -Self.pad, dy: -Self.pad))
    }

    @MainActor private static func picture(_ proposed: String?) -> UIImage {
        let side = proposed == nil ? dotSize : badgeSize
        let size = CGSize(width: side + 2 * pad, height: side + 2 * pad)
        return UIGraphicsImageRenderer(size: size).image { renderer in
            let circle = CGRect(x: pad, y: pad, width: side, height: side)
            if let proposed {
                badge(in: circle, colour: proposed, context: renderer.cgContext)
            } else {
                dot(in: circle, context: renderer.cgContext)
            }
        }
    }

    private static func dot(in circle: CGRect, context: CGContext) {
        context.setFillColor(UIColor(red: 20 / 255, green: 20 / 255, blue: 24 / 255, alpha: 0.55).cgColor)
        context.fillEllipse(in: circle)
        context.setStrokeColor(UIColor.white.withAlphaComponent(0.85).cgColor)
        context.setLineWidth(1.25)
        context.strokeEllipse(in: circle)
    }

    private static func badge(in circle: CGRect, colour: String, context: CGContext) {
        context.setFillColor(UIColor(HoldPalette.stroke(colour)).cgColor)
        context.fillEllipse(in: circle)
        context.setStrokeColor(UIColor.white.cgColor)
        context.setLineWidth(1)
        context.strokeEllipse(in: circle)
        let scale = badgeSize / 24 * 0.75
        let place = CGAffineTransform(translationX: circle.midX - 12 * scale, y: circle.midY - 12 * scale)
            .scaledBy(x: scale, y: scale)
        let glyph = HighlightSign.question.path.applying(place).cgPath
        context.setLineCap(.round)
        for (ink, width) in [(HighlightLook.edge, 3.0), (UIColor.white, 1.4)] {
            context.setStrokeColor(ink.cgColor)
            context.setLineWidth(width)
            context.addPath(glyph)
            context.strokePath()
        }
    }
}
