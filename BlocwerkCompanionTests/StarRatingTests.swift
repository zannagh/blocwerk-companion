import SwiftUI
import Testing
@testable import Blocwerk

/// The average's stars as they are drawn.
@MainActor
struct StarRatingTests {
    /// The middle of every star that is full at this average is gold, and of the next one that is not half full is not:
    /// a text cut short would end in "…" there.
    @Test(arguments: [(3.5, 3), (4.2, 4), (4.9, 4), (5, 5), (0, 0)])
    func everyFullStarIsDrawn(average: Double, full: Int) throws {
        let renderer = ImageRenderer(content: StarRating(value: average, size: 40))
        renderer.scale = 2
        let image = try #require(renderer.cgImage)
        let golds = try (0..<5).map { try isGold(image, x: (CGFloat($0) + 0.5) / 5) }
        #expect(Array(golds.prefix(full)) == Array(repeating: true, count: full))
        if average == Double(full) || average - Double(full) < 0.4, full < 5 {
            #expect(!golds[full])
        }
    }

    /// Gold has far more red than blue; the empty star is grey.
    private func isGold(_ image: CGImage, x: CGFloat) throws -> Bool {
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        let size = CGSize(width: image.width, height: image.height)
        context.draw(image, in: CGRect(origin: CGPoint(x: -(x * size.width).rounded(), y: -(size.height / 2).rounded()), size: size))
        #expect(pixel[3] > 200, "no star at \(x)")
        return Int(pixel[0]) - Int(pixel[2]) > 80
    }
}
