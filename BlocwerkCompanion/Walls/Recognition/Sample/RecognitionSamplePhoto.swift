#if DEBUG
import UIKit

/// The picture of the made-up wall: plywood, bolt holes and the holds in their colours.
@MainActor
enum RecognitionSamplePhoto {
    static func image(of wall: RecognitionSampleWall) -> UIImage {
        if let photo = wall.photo.flatMap({ UIImage(contentsOfFile: $0.path) }) {
            // As wide as an instance sends it.
            let size = CGSize(width: 1600, height: 1600 * photo.size.height / photo.size.width)
            return photo.preparingThumbnail(of: size) ?? photo
        }
        let format = UIGraphicsImageRendererFormat()
        (format.scale, format.opaque) = (1, true)
        return UIGraphicsImageRenderer(size: wall.size, format: format).image { renderer in
            let context = renderer.cgContext
            paintWood(context, wall.size)
            for hold in wall.holds {
                paint(hold, context)
            }
        }
    }

    private static func paintWood(_ context: CGContext, _ size: CGSize) {
        var random = RecognitionSampleWall.Seeded(state: 7)
        let (width, height) = (size.width / 3, size.height / 2)
        for sheet in 0..<6 {
            let tone = random.next(-0.03...0.03)
            let area = CGRect(x: Double(sheet % 3) * width, y: Double(sheet / 3) * height, width: width, height: height)
            UIColor(red: 0.81 + tone, green: 0.67 + tone, blue: 0.49 + tone, alpha: 1).setFill()
            context.fill(area)
            for _ in 0..<60 {
                UIColor(red: 0.48, green: 0.31, blue: 0.15, alpha: random.next(0.04...0.13)).setFill()
                context.fill(CGRect(
                    x: area.minX, y: area.minY + random.next(0...height), width: width, height: random.next(0.8...3)))
            }
            UIColor(red: 0.26, green: 0.16, blue: 0.07, alpha: 0.55).setStroke()
            context.stroke(area, width: 2.5)
        }
        UIColor(white: 0.08, alpha: 0.75).setFill()
        for y in stride(from: 38.0, to: size.height - 90, by: 62) {
            for x in stride(from: 36.0, to: size.width, by: 62) {
                context.fillEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
            }
        }
        UIColor(red: 0.15, green: 0.19, blue: 0.28, alpha: 1).setFill()
        context.fill(CGRect(x: 0, y: size.height - 74, width: size.width, height: 74))
    }

    private static func paint(_ hold: RecognitionSampleWall.Hold, _ context: CGContext) {
        let path = CGMutablePath()
        path.addLines(between: hold.outline)
        path.closeSubpath()
        let base = HoldPalette.color(hold.color ?? "white").hex
        let color = UIColor(
            red: Double(base >> 16 & 0xFF) / 255, green: Double(base >> 8 & 0xFF) / 255, blue: Double(base & 0xFF) / 255, alpha: 1)
        let radius = hold.radius
        context.saveGState()
        context.setShadow(offset: CGSize(width: radius * 0.13, height: radius * 0.25), blur: radius * 0.36)
        context.addPath(path)
        context.setFillColor(color.cgColor)
        context.fillPath()
        context.restoreGState()
        context.saveGState()
        context.addPath(path)
        context.clip()
        let shades = [UIColor(white: 1, alpha: 0.36).cgColor, UIColor(white: 1, alpha: 0).cgColor, UIColor(white: 0, alpha: 0.45).cgColor]
        if let gradient = CGGradient(colorsSpace: nil, colors: shades as CFArray, locations: [0, 0.42, 1]) {
            let light = CGPoint(x: hold.centre.x - radius * 0.3, y: hold.centre.y - radius * 0.42)
            context.drawRadialGradient(
                gradient, startCenter: light, startRadius: 0, endCenter: hold.centre, endRadius: radius * 1.15,
                options: .drawsAfterEndLocation)
        }
        context.restoreGState()
        UIColor(white: 0.1, alpha: 0.7).setFill()
        let bolt = max(radius * 0.11, 1)
        context.fillEllipse(in: CGRect(x: hold.centre.x - bolt, y: hold.centre.y - bolt, width: 2 * bolt, height: 2 * bolt))
    }
}
#endif
