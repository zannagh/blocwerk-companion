import CoreGraphics
import Foundation
import ImageIO
import Testing
@testable import Blocwerk

struct DepthEncodingTests {
    @Test(arguments: [
        (Float(1.2345), UInt16(1235)), (0.001, 1), (65.535, 65535),
        (0, 0), (-1, 0), (70, 0), (.nan, 0), (.infinity, 0),
    ])
    func roundsToWholeMillimetres(metres: Float, expected: UInt16) {
        #expect(DepthMillimetres.value(metres: metres) == expected)
    }

    @Test func storesDepthAsSixteenBitPNGWithoutChangingValues() throws {
        let metres: [Float] = [0.001, 0.25, 1, 2.5, 5.001, .nan]
        let bytes = metres.withUnsafeBufferPointer { Data(buffer: $0) }
        let plane = PlaneData(width: 3, height: 2, format: .float32Metres, bytes: bytes)

        let image = try decode(GrayPNGEncoder.depth(plane))
        let pixels = try #require(image.dataProvider?.data as Data?)
        let little = image.byteOrderInfo == .order16Little
        let values = (0..<6).map { index in
            let offset = (index / 3) * image.bytesPerRow + (index % 3) * 2
            let first = UInt16(pixels[offset])
            let second = UInt16(pixels[offset + 1])
            return little ? second << 8 | first : first << 8 | second
        }

        #expect(image.bitsPerComponent == 16)
        #expect(image.bitsPerPixel == 16)
        #expect(values == [1, 250, 1000, 2500, 5001, 0])
    }

    @Test func storesConfidenceAsEightBitPNGWithoutChangingValues() throws {
        let plane = PlaneData(width: 3, height: 1, format: .uint8Confidence, bytes: Data([0, 1, 2]))

        let image = try decode(GrayPNGEncoder.confidence(plane))
        let pixels = try #require(image.dataProvider?.data as Data?)

        #expect(image.bitsPerPixel == 8)
        #expect(Array(pixels.prefix(3)) == [0, 1, 2])
    }

    private func decode(_ png: Data) throws -> CGImage {
        let source = try #require(CGImageSourceCreateWithData(png as CFData, nil))
        return try #require(CGImageSourceCreateImageAtIndex(source, 0, nil))
    }
}
