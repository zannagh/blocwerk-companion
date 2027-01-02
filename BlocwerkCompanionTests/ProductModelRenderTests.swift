import CoreGraphics
import Foundation
import Testing
@testable import Blocwerk

/// Colours and the way up as the website's viewer draws them: its lights, sRGB, +y up.
@MainActor
struct ProductModelRenderTests {
    private typealias Samples = ProductModelSamples

    private func pixel(_ image: CGImage, _ x: Int, _ y: Int) -> [Int] {
        var bytes = [UInt8](repeating: 0, count: 4)
        let context = CGContext(
            data: &bytes, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        context.draw(image, in: CGRect(x: -x, y: y - image.height + 1, width: image.width, height: image.height))
        return bytes.map(Int.init)
    }

    @Test func thePicturesTopIsUpAndNothingIsBehindIt() throws {
        let mesh = try ProductModelReader.read(try Samples.glb())
        let renderer = try #require(ProductModelRenderer(mesh: mesh))
        let image = try #require(renderer.image(width: 200, height: 200, orbit: ProductModelOrbit()))
        let (top, bottom) = (pixel(image, 100, 80), pixel(image, 100, 120))
        #expect(top[0] > 100 && top[2] < 60, "\(top)")
        #expect(bottom[2] > 100 && bottom[0] < 60, "\(bottom)")
        #expect(pixel(image, 2, 2)[3] == 0)
    }

    /// A mid grey facing the camera's start, computed by hand from the website's lights: hemisphere white over 0x666666
    /// at 2.2, a sun of 1.2 that goes with the camera, roughness 0.8, no metal, linear light written as sRGB.
    @Test func aGreyComesOutAsTheWebsiteLightsIt() throws {
        let grey = Samples.colour(0.5, 0.5, 0.5)
        let mesh = try ProductModelReader.read(try Samples.glb(picture: Samples.picture(top: grey, bottom: grey)))
        let renderer = try #require(ProductModelRenderer(mesh: mesh))
        let image = try #require(renderer.image(width: 200, height: 200, orbit: ProductModelOrbit()))
        let value = pixel(image, 100, 100)
        #expect(abs(value[0] - 104) <= 3 && value[0] == value[1] && value[1] == value[2], "\(value)")
    }
}
