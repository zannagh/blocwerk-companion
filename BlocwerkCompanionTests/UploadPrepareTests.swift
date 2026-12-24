import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct UploadPrepareTests {
    @Test func aLibraryPhotoBecomesAJpegPartForTheGallery() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 6_000, height: 4_000)).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 6_000, height: 4_000))
        }
        let job = try UploadPreparer.photo(try #require(image.pngData()), wallId: UploadTestKit.wall, instance: "i")
        let body = try Data(contentsOf: job.bodyFile)
        #expect(body.range(of: Data("filename=\"photo.jpg\"\r\nContent-Type: image/jpeg".utf8)) != nil)
        #expect(job.byteCount == Int64(body.count))
        #expect(job.byteCount < UploadLimits.maxPhotoBytes)
        #expect(job.target == .wallPhoto(wallId: UploadTestKit.wall))
        UploadFiles.remove(job.bodyFile)
        #expect(throws: UploadPrepareError.notAnImage) { _ = try UploadPreparer.photo(Data([1, 2, 3]), wallId: UploadTestKit.wall, instance: "i") }
    }

    @Test func aPhotoIsScaledToTheLongSideLimit() throws {
        let image = UIGraphicsImageRenderer(size: CGSize(width: 8_000, height: 2_000)).image { _ in }
        let jpeg = try PhotoUploadPrep.prepare(try #require(image.pngData()))
        let result = try #require(UIImage(data: jpeg))
        #expect(max(result.size.width, result.size.height) * result.scale <= UploadLimits.photoLongSide)
    }

    @Test func aClipBodyHasTheFileThePosterAndTheName() throws {
        let file = UploadFiles.directory.appending(path: "clip-test.mov")
        try Data(repeating: 9, count: 5_000).write(to: file)
        defer { UploadFiles.remove(file) }
        let job = try UploadPreparer.clip(
            file: file, contentType: "video/quicktime", thumbnail: Data([1, 2, 3]), place: .wall(UploadTestKit.wall), boulderId: UploadTestKit.boulder, instance: "i")
        let body = try Data(contentsOf: job.bodyFile)
        defer { UploadFiles.remove(job.bodyFile) }
        for fragment in ["name=\"file\"; filename=\"clip-test.mov\"", "Content-Type: video/quicktime", "name=\"thumbnail\"", "name=\"fileName\"\r\n\r\nclip-test.mov"] {
            #expect(body.range(of: Data(fragment.utf8)) != nil, "missing \\(fragment)")
        }
        #expect(job.target == .betaVideo(wallId: UploadTestKit.wall, boulderId: UploadTestKit.boulder))
    }

    @Test func aClipOverAGibibyteIsRefusedBeforeAnythingIsSent() throws {
        let file = UploadFiles.directory.appending(path: "huge-test.mov")
        FileManager.default.createFile(atPath: file.path(percentEncoded: false), contents: nil)
        let handle = try FileHandle(forWritingTo: file)
        try handle.truncate(atOffset: UInt64(UploadLimits.maxClipBytes) + 1)
        try handle.close()
        defer { UploadFiles.remove(file) }
        #expect(throws: UploadPrepareError.clipTooLarge) {
            _ = try UploadPreparer.clip(file: file, contentType: "video/mp4", thumbnail: nil, place: .wall(UploadTestKit.wall), boulderId: UploadTestKit.boulder, instance: "i")
        }
        #expect(UploadPrepareError.clipTooLarge.message == "This clip is over 1 GiB. Trim or compress it and add it again.")
    }
}
