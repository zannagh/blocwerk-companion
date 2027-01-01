@testable import Blocwerk
import CoreGraphics
import CoreVideo
import Foundation
import ImageIO
import RealityKit
import Testing

/// The pictures as they go into Apple's computation: full size ones need more memory than an iPhone gives the app.
struct HoldScanSamplesTests {
    private let folder = HoldScanFolder(
        url: .temporaryDirectory.appending(path: "HoldScanSamplesTests-\(UUID().uuidString)", directoryHint: .isDirectory))

    @Test func aFullSizePictureGoesInAtHalfTheSideAndStaysAsItIsOnDisk() throws {
        defer { try? FileManager.default.removeItem(at: folder.url) }
        let saved = try takePicture(width: 4032, height: 3024)

        let sample = try #require(reconstruction.samples.makeIterator().next())

        #expect(CVPixelBufferGetWidth(sample.image) == 2016)
        #expect(CVPixelBufferGetHeight(sample.image) == 1512)
        #expect(sample.metadata[kCGImagePropertyPixelWidth as String] as? Int == 2016)
        #expect(sample.metadata[kCGImagePropertyPixelHeight as String] as? Int == 1512)
        let exif = try #require(sample.metadata[kCGImagePropertyExifDictionary as String] as? [String: Any])
        #expect(exif[kCGImagePropertyExifPixelXDimension as String] as? Int == 2016)
        #expect(exif[kCGImagePropertyExifPixelYDimension as String] as? Int == 1512)
        #expect(abs((exif[kCGImagePropertyExifFocalLength as String] as? Double ?? 0) - 6.86) < 0.01)
        // The depth has a size of its own.
        #expect(sample.depthDataMap.map(CVPixelBufferGetWidth) == 4)
        #expect(try Data(contentsOf: folder.pictures.appending(path: "0001.heic")) == saved)
    }

    @Test func theWholePictureIsInTheSmallerOne() throws {
        defer { try? FileManager.default.removeItem(at: folder.url) }
        try takePicture(width: 4032, height: 3024)

        let image = try #require(reconstruction.samples.makeIterator().next()).image

        // White on the left, black on the right.
        #expect(brightness(of: image, x: 20, y: 20) > 200)
        #expect(brightness(of: image, x: 980, y: 1490) > 200)
        #expect(brightness(of: image, x: 1040, y: 20) < 50)
        #expect(brightness(of: image, x: 1995, y: 1490) < 50)
    }

    @Test func aSmallPictureIsNotMadeLarger() throws {
        defer { try? FileManager.default.removeItem(at: folder.url) }
        try takePicture(width: 400, height: 300)

        let sample = try #require(reconstruction.samples.makeIterator().next())

        #expect(CVPixelBufferGetWidth(sample.image) == 400)
        #expect(CVPixelBufferGetHeight(sample.image) == 300)
    }

    @Test func aLargeScanGoesInWithFortyPicturesSpreadOverIt() throws {
        defer { try? FileManager.default.removeItem(at: folder.url) }
        try FileManager.default.createDirectory(at: folder.pictures, withIntermediateDirectories: true)
        for number in 1...80 {
            try folder.write(picture(number), image: Data([1]), depth: nil)
        }

        let numbers = reconstruction.samples.pictures.map(\.number)

        #expect(numbers.count == 40)
        #expect(numbers.first == 1)
        #expect(numbers.last == 80)
        #expect(zip(numbers, numbers.dropFirst()).allSatisfy { (2...3).contains($1 - $0) })
        #expect(folder.readPictures().count == 80)
        // As on a Mac.
        var unlimited = reconstruction
        unlimited.mostPictures = nil
        #expect(unlimited.samples.pictures.count == 80)
    }

    @Test(arguments: [0, 1, 39, 40, 41, 42, 57, 79, 80, 81, 200])
    func theSpreadKeepsBothEndsAndNoPictureTwice(count: Int) {
        let all = Array(0..<count)

        let some = all.spread(atMost: 40)

        #expect(some.count == min(count, 40))
        #expect(some.first == all.first)
        #expect(some.last == all.last)
        #expect(Set(some).count == some.count)
        #expect(some == some.sorted())
        let gaps = zip(some, some.dropFirst()).map { $1 - $0 }
        #expect((gaps.max() ?? 0) - (gaps.min() ?? 0) <= 1)
    }

    @Test func theScanSaysHowManyPicturesWereUsedOfHowMany() {
        var result = HoldScanResult(
            pictures: 40, takenPictures: 80, placedPictures: 39, size: [0.1, 0.1, 0.1], triangles: 1, modelBytes: 1)
        var lines = HoldTimesText.numbers(of: result).map { "\($0.title): \($0.value)" }
        #expect(lines.contains("Pictures used: 39 of 40"))
        #expect(lines.contains("Pictures in the scan: 80"))

        result.takenPictures = nil
        lines = HoldTimesText.numbers(of: result).map(\.title)
        #expect(!lines.contains("Pictures in the scan"))
    }

    private func picture(_ number: Int, width: Int = 4, height: Int = 3) -> HoldPicture {
        HoldPicture(
            number: number, takenAt: .now, pose: (0..<16).map(Float.init), focalLength: [1, 1], principalPoint: [1, 1],
            width: width, height: height, depthWidth: 4, depthHeight: 3)
    }

    private var reconstruction: HoldReconstruction {
        let record = HoldScanRecord(
            id: UUID(), name: "Hold 1", way: .wallGuide, createdAt: .now, device: "iPhone17,1", system: "27.3")
        return HoldReconstruction(folder: folder, record: record, uncut: folder.uncut, model: folder.model)
    }

    @discardableResult
    private func takePicture(width: Int, height: Int) throws -> Data {
        try FileManager.default.createDirectory(at: folder.pictures, withIntermediateDirectories: true)
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue))
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width / 2, height: height))
        let exif: [String: Any] = [
            kCGImagePropertyExifFocalLength as String: 6.86, kCGImagePropertyExifPixelXDimension as String: width,
            kCGImagePropertyExifPixelYDimension as String: height,
        ]
        let image = try HoldPictureWriter.heic(of: #require(context.makeImage()), exif: exif, device: "iPhone17,1")
        try folder.write(picture(1, width: width, height: height), image: image, depth: Data(count: 4 * 3 * 4))
        return image
    }

    private func brightness(of image: CVPixelBuffer, x: Int, y: Int) -> Int {
        CVPixelBufferLockBaseAddress(image, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(image, .readOnly) }
        let row = CVPixelBufferGetBytesPerRow(image)
        return CVPixelBufferGetBaseAddress(image).map { Int($0.load(fromByteOffset: y * row + x * 4, as: UInt8.self)) } ?? -1
    }
}
