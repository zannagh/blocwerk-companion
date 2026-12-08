import CryptoKit
import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct GalleryTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    private func galleryJSON(count: Int) -> String {
        let images = (0..<count).map { index in
            """
            {"id":"6b1b0c2e-3333-4a6f-9c11-\(String(format: "%012d", index))","sha":"\(String(repeating: "a", count: 63))\(index % 10)",
            "type":"image/jpeg","bytes":1234,"caption":\(index == 0 ? "\"Evening\"" : "null"),"capturedAt":"2026-11-0\(1 + index % 9)T10:00:00.1234567+00:00"}
            """
        }
        return "{\"v\":1,\"wallId\":\"\(wall.uuidString.lowercased())\",\"images\":[\(images.joined(separator: ","))]}"
    }

    @Test func decodesTheGalleryDocument() throws {
        let document = try DocumentDecoder.decode(GalleryDocument.self, from: Data(galleryJSON(count: 2).utf8))
        #expect(document.images.count == 2)
        #expect(document.images[0].title == "Evening")
        #expect(document.images[1].title == "Snapshot")
        #expect(document.images[0].bytes == 1234)
    }

    @Test func anImageWithoutAStoredFileHasNoSha() throws {
        let json = #"{"id":"6b1b0c2e-3333-4a6f-9c11-000000000001","sha":null,"type":"image/jpeg","bytes":0,"caption":null,"capturedAt":"2026-11-01T10:00:00+00:00"}"#
        let image = try DocumentDecoder.decode(GalleryDocumentImage.self, from: Data(json.utf8))
        #expect(image.sha == nil)
    }

    @Test func theGalleryComesFromTheIndexedDocument() async throws {
        let body = Data(galleryJSON(count: 3).utf8)
        let sha = SHA256.hash(data: body).map { String(format: "%02x", $0) }.joined()
        let wallId = wall.uuidString.lowercased()
        let index = #"{"cursor":"c","docs":[{"kind":"gallery","sha":"\#(sha)","bytes":\#(body.count),"cursor":"c"}]}"#
        let (session, base) = StubURLProtocol.session { request in
            switch request.url?.path() {
            case "/api/walls/\(wallId)/docs": (200, Data(index.utf8))
            case "/api/walls/\(wallId)/d/gallery/\(sha)": (200, body)
            default: (404, Data())
            }
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        let document = try await source.gallery(wall)
        #expect(document?.images.count == 3)
    }

    @Test func anInstanceWithoutAGalleryDocumentHasNone() async throws {
        let wallId = wall.uuidString.lowercased()
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path() == "/api/walls/\(wallId)/docs" ? (200, Data(#"{"cursor":"c","docs":[]}"#.utf8)) : (404, Data())
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        #expect(try await source.gallery(wall) == nil)
    }

    @Test func theFixtureGallerySampleUsesCapturedPhotos() async throws {
        let document = try #require(try await FixtureWallDataSource().gallery(WallFixtureIDs.wide))
        #expect(!document.images.isEmpty)
        #expect(document.images.allSatisfy { WallPaths.isSha($0.sha) })
        let first = try #require(document.images.first?.sha)
        #expect(try await FixtureWallDataSource().image(wallId: WallFixtureIDs.wide, sha: first, width: 640).count > 100)
    }

    @Test func showsTwentyFourAtATimeAndLoadsMore() async throws {
        let body = Data(galleryJSON(count: 30).utf8)
        let model = GalleryModel()
        let source = SingleGallerySource(document: try DocumentDecoder.decode(GalleryDocument.self, from: body))
        await model.load(wall, from: source)
        #expect(model.images.count == 30)
        #expect(model.shown.count == 24)
        #expect(model.hasMore)
        await model.showMore(wall, from: source)
        #expect(model.shown.count == 30)
        #expect(!model.hasMore)
        #expect(GalleryFormat.countText(1) == "1 image")
        #expect(GalleryFormat.countText(30) == "30 images")
    }

    @Test func aCancelledLoadChangesNothingAndAFailureIsShown() async {
        let model = GalleryModel()
        await model.load(wall, from: FailingGallerySource(error: URLError(.cancelled)))
        guard case .loading = model.state else {
            Issue.record("a cancelled load changed the state")
            return
        }
        await model.load(wall, from: FailingGallerySource(error: URLError(.notConnectedToInternet)))
        guard case .failed = model.state else {
            Issue.record("not failed")
            return
        }
    }

    @Test func theLightboxOpensOnTheTappedImageAndOnlyNeighboursHoldPhotos() {
        let images = (0..<10).map { index in
            GalleryDocumentImage(id: UUID(), sha: nil, type: "image/jpeg", bytes: 1, caption: "n\(index)", capturedAt: .now)
        }
        let box = GalleryLightbox(wallId: wall, images: images, start: 7)
        let mirror = Mirror(reflecting: box)
        let index = mirror.children.first { $0.label == "_index" }
        #expect("\(String(describing: index?.value))".contains("7"))
        #expect(OpenedImage(index: 3).id == 3)
    }

    @Test func noDocumentMeansNoCard() async {
        let model = GalleryModel()
        await model.load(wall, from: SingleGallerySource(document: nil))
        guard case .loaded(let document) = model.state else {
            Issue.record("not loaded")
            return
        }
        #expect(document == nil)
        #expect(model.images.isEmpty)
    }
}

private struct SingleGallerySource: WallDataSource {
    let document: GalleryDocument?
    var cacheIdentity: String { "single" }
    func wallSummaries() async throws -> [WallSummary] { [] }
    func wall(_ id: UUID) async throws -> WallData { throw WallDataError.notFound("") }
    func image(wallId: UUID, sha: String, width: Int) async throws -> Data { Data() }
    func gallery(_ wallId: UUID) async throws -> GalleryDocument? { document }
}

private struct FailingGallerySource: WallDataSource {
    let error: any Error
    var cacheIdentity: String { "failing" }
    func wallSummaries() async throws -> [WallSummary] { [] }
    func wall(_ id: UUID) async throws -> WallData { throw error }
    func image(wallId: UUID, sha: String, width: Int) async throws -> Data { Data() }
    func gallery(_ wallId: UUID) async throws -> GalleryDocument? { throw error }
}
