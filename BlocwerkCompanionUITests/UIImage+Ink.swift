import UIKit

extension UIImage {
    /// How far from the left, in points, the first pixel stands that differs from the corner's colour, between two
    /// heights (0 the top, 1 the bottom).
    func firstInk(from top: CGFloat, to bottom: CGFloat) -> CGFloat? {
        guard let cgImage else {
            return nil
        }
        let width = cgImage.width
        let height = cgImage.height
        var pixels = [UInt8](repeating: 0, count: width * height)
        guard let context = CGContext(
            data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width,
            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
        else {
            return nil
        }
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        let rows = Int(CGFloat(height) * top)..<Int(CGFloat(height) * bottom)
        let column = (0..<width).first { x in
            rows.contains { y in abs(Int(pixels[y * width + x]) - Int(pixels[0])) > 60 }
        }
        return column.map { CGFloat($0) * size.width / CGFloat(width) }
    }
}
