import CoreGraphics
import Foundation

/// The web's usage heat (`usage-heat.js`): a Gaussian splat per hold, as wide as the hold's radius times 2.2 and as
/// high as its count against the busiest hold (lifted by a gamma of 0.7), summed on a 480-wide grid and coloured from
/// dark blue through cyan, green and yellow to red, a little more opaque where it is hot.
enum HeatField {
    static let gridWidth = 480
    private static let splat = 2.2
    private static let gamma = 0.7
    private static let alphaRange = (0.42, 0.62)
    private static let stops: [(Double, Double, Double, Double)] = [
        (0.00, 38, 52, 160), (0.25, 0, 170, 230), (0.50, 60, 200, 90), (0.75, 250, 220, 40), (1.00, 215, 40, 35),
    ]

    /// The summed field, row by row, each cell clamped to 0…1.
    static func field(holds: [(x: Double, y: Double, radius: Double, count: Int)], max: Int, aspect: Double) -> (width: Int, height: Int, values: [Double]) {
        let width = gridWidth
        let height = Swift.max(1, Int((Double(width) / Swift.max(aspect, 0.01)).rounded()))
        var values = [Double](repeating: 0, count: width * height)
        for hold in holds where hold.count > 0 {
            let sx = Swift.max(1.5, hold.radius * Double(width) * splat)
            let sy = Swift.max(1.5, hold.radius * Double(height) * splat)
            let amplitude = pow(Double(hold.count) / Double(Swift.max(max, 1)), gamma)
            let cx = hold.x * Double(width)
            let cy = hold.y * Double(height)
            let (y0, y1) = (Swift.max(0, Int(cy - 3 * sy)), Swift.min(height - 1, Int(cy + 3 * sy) + 1))
            let (x0, x1) = (Swift.max(0, Int(cx - 3 * sx)), Swift.min(width - 1, Int(cx + 3 * sx) + 1))
            guard y0 <= y1, x0 <= x1 else {
                continue
            }
            for y in y0...y1 {
                let dy = (Double(y) - cy) / sy
                for x in x0...x1 {
                    let dx = (Double(x) - cx) / sx
                    values[y * width + x] += amplitude * exp(-0.5 * (dx * dx + dy * dy))
                }
            }
        }
        return (width, height, values.map { Swift.min(1, $0) })
    }

    /// The colour of a field value: red, green, blue, alpha, 0…255.
    static func colour(_ value: Double) -> (UInt8, UInt8, UInt8, UInt8) {
        let t = Swift.min(Swift.max(value, 0), 1)
        let upper = stops.firstIndex { $0.0 >= t } ?? stops.count - 1
        let (a, b) = (stops[Swift.max(upper - 1, 0)], stops[Swift.max(upper, 1)])
        let f = b.0 == a.0 ? 0 : (t - a.0) / (b.0 - a.0)
        func mix(_ p: Double, _ q: Double) -> UInt8 { UInt8((p + (q - p) * f).rounded()) }
        let alpha = 255 * (alphaRange.0 + (alphaRange.1 - alphaRange.0) * t)
        return (mix(a.1, b.1), mix(a.2, b.2), mix(a.3, b.3), UInt8(alpha.rounded()))
    }

    /// The field as an image to lay over the photo.
    static func image(holds: [(x: Double, y: Double, radius: Double, count: Int)], max: Int, aspect: Double) -> CGImage? {
        let field = field(holds: holds, max: max, aspect: aspect)
        var pixels = [UInt8](repeating: 0, count: field.width * field.height * 4)
        for (index, value) in field.values.enumerated() {
            let (r, g, b, a) = colour(value)
            let alpha = Double(a) / 255
            // Premultiplied, as Core Graphics wants it.
            pixels[index * 4] = UInt8(Double(r) * alpha)
            pixels[index * 4 + 1] = UInt8(Double(g) * alpha)
            pixels[index * 4 + 2] = UInt8(Double(b) * alpha)
            pixels[index * 4 + 3] = a
        }
        guard let provider = CGDataProvider(data: Data(pixels) as CFData) else {
            return nil
        }
        return CGImage(
            width: field.width, height: field.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: field.width * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
}
