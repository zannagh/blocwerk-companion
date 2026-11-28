import Foundation
import Synchronization
import Testing
import UIKit
@testable import Blocwerk

@MainActor
struct UploadBodyTests {
    @Test func theBodyIsMultipartWithEveryPartAndTheFileStreamed() throws {
        let source = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let payload = Data((0..<3_000_000).map { UInt8($0 % 251) })
        try payload.write(to: source)
        let body = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let size = try MultipartBody.write([
            .file(name: "file", fileName: "a \"quoted\"\nname.mov", contentType: "video/quicktime", source: source),
            .data(name: "thumbnail", fileName: "t.jpg", contentType: "image/jpeg", bytes: Data([1, 2, 3])),
            .data(name: "fileName", fileName: nil, contentType: nil, bytes: Data("a.mov".utf8)),
        ], boundary: "B", to: body)
        let written = try Data(contentsOf: body)
        #expect(Int64(written.count) == size)
        let text = String(decoding: written.prefix(220), as: UTF8.self)
        #expect(text.hasPrefix("--B\r\nContent-Disposition: form-data; name=\"file\"; filename=\"a %22quoted%22name.mov\"\r\nContent-Type: video/quicktime\r\n\r\n"))
        #expect(written.range(of: payload) != nil)
        #expect(written.suffix(7) == Data("--B--\r\n".utf8))
        let tail = String(decoding: written.suffix(260), as: UTF8.self)
        #expect(tail.contains("name=\"thumbnail\"; filename=\"t.jpg\""))
        #expect(tail.contains("name=\"fileName\"\r\n\r\na.mov\r\n"))
    }

    @Test func theRequestCarriesTheReplayKeyTheBoundaryAndTheKey() async throws {
        let job = try UploadTestKit.job(video: true)
        let request = try await UploadRequestFactory.make(for: job, client: UploadTestKit.client())
        #expect(request.httpMethod == "POST")
        #expect(request.url?.path() == "/api/v1/walls/\(UploadTestKit.wall.uuidString.lowercased())/boulders/\(UploadTestKit.boulder.uuidString.lowercased())/beta-videos")
        #expect(request.url?.query() == "clientRequestId=\(job.id.uuidString.lowercased())")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "multipart/form-data; boundary=bwk-b")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer bwk_k")
        #expect(request.timeoutInterval == 1_800)
        let photo = try await UploadRequestFactory.make(for: try UploadTestKit.job(), client: UploadTestKit.client())
        #expect(photo.url?.path() == "/api/v1/walls/\(UploadTestKit.wall.uuidString.lowercased())/gallery")
    }
}
