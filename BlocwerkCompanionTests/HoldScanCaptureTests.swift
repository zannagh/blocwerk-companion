@testable import Blocwerk
import CoreGraphics
import Foundation
import ImageIO
import Testing

/// What can be said about the capture without a camera.
struct HoldScanCaptureTests {
    @Test func leavingWaitsUntilThePicturesAreSaved() {
        #expect(AppleHoldCapture.Leaving(.capturing) == .finishes)
        #expect(AppleHoldCapture.Leaving(.finishing) == .waits)
        #expect(AppleHoldCapture.Leaving(.completed) == .waits)
        #expect(AppleHoldCapture.Leaving(.finishing, waited: .seconds(14)) == .waits)
        #expect(AppleHoldCapture.Leaving(.finishing, waited: .seconds(15)) == .goes)
        #expect(AppleHoldCapture.Leaving(.ready) == .cancels)
        #expect(AppleHoldCapture.Leaving(.detecting) == .cancels)
    }

    @Test func onlyTheFirstTakesATicket() {
        let ticket = ShotTicket()
        #expect(ticket.take())
        #expect(!ticket.take())
    }

    @Test func aPictureNamesItsCamera() throws {
        let context = try #require(CGContext(
            data: nil, width: 64, height: 64, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        let exif: [String: Any] = [kCGImagePropertyExifFocalLength as String: 6.86]

        let data = try HoldPictureWriter.heic(of: try #require(context.makeImage()), exif: exif, device: "iPhone18,1")

        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))
        let notes = try #require(CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any])
        let tiff = try #require(notes[kCGImagePropertyTIFFDictionary as String] as? [String: Any])
        #expect(tiff[kCGImagePropertyTIFFMake as String] as? String == "Apple")
        #expect(tiff[kCGImagePropertyTIFFModel as String] as? String == "iPhone18,1")
        let written = try #require(notes[kCGImagePropertyExifDictionary as String] as? [String: Any])
        #expect(abs((written[kCGImagePropertyExifFocalLength as String] as? Double ?? 0) - 6.86) < 0.01)
    }
}
