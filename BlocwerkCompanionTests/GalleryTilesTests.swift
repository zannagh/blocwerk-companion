import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct GalleryTilesTests {
    private let wall = UUID(uuidString: "5C97D764-DE30-4729-876A-057113711C6A")!

    private func tile(_ index: Int, source: String, caption: String? = nil) -> String {
        """
        {"id":"6b1b0c2e-3333-4a6f-9c11-\(String(format: "%012d", index))","source":"\(source)","label":"x",
        "contentType":"image/jpeg","sizeBytes":2048,"caption":\(caption.map { "\"\($0)\"" } ?? "null"),
        "capturedAt":"2026-11-01T10:00:00.1234567+00:00","sha":"\(String(repeating: "b", count: 64))","url":"/api/walls/x/a/b"}
        """
    }

    private func source(_ handler: @escaping StubURLProtocol.Handler) -> HTTPWallDataSource {
        let (session, base) = StubURLProtocol.session(handler)
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        return HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
    }

    @Test func thePathPagesLikeTheWeb() {
        #expect(APIClient.galleryPath(wallId: wall, skip: 24, take: 24)
            == "/api/v1/walls/5c97d764-de30-4729-876a-057113711c6a/gallery?skip=24&take=24")
        #expect(APIClient.galleryPath(wallId: wall, skip: -3, take: 24).contains("skip=0&"))
    }

    @Test func tilesCarryTheWebsLabels() throws {
        let json = "[\(tile(0, source: "Uploaded", caption: "Evening")),\(tile(1, source: "WallPhoto")),\(tile(2, source: "ResetPhoto")),\(tile(3, source: "Later"))]"
        let tiles = try DocumentDecoder.decode([GalleryItemResponse].self, from: Data(json.utf8)).map(\.image)
        #expect(tiles.map(\.kind) == [.uploaded, .wallPhoto, .resetPhoto, .resetPhoto])
        #expect(tiles.map(\.title) == ["Evening", "Current photo", "Earlier photo", "Earlier photo"])
        #expect(tiles[0].bytes == 2048)
        #expect(tiles[0].type == "image/jpeg")
    }

    @Test func aDocumentSnapshotIsUploaded() throws {
        let json = #"{"id":"6b1b0c2e-3333-4a6f-9c11-000000000001","sha":null,"type":"image/jpeg","bytes":0,"caption":null,"capturedAt":"2026-11-01T10:00:00+00:00"}"#
        let image = try DocumentDecoder.decode(GalleryDocumentImage.self, from: Data(json.utf8))
        #expect(image.kind == .uploaded)
        #expect(image.title == "Snapshot")
    }

    @Test func theModelPagesThroughTheTiles() async throws {
        let full = "[" + (0..<24).map { tile($0, source: "Uploaded") }.joined(separator: ",") + "]"
        let last = "[\(tile(30, source: "WallPhoto"))]"
        let source = source { request in
            request.url?.query()?.contains("skip=0") == true ? (200, Data(full.utf8)) : (200, Data(last.utf8))
        }
        let model = GalleryModel()
        await model.load(wall, from: source)
        #expect(model.images.count == 24)
        #expect(model.hasMore)
        await model.showMore(wall, from: source)
        #expect(model.images.count == 25)
        #expect(model.images.last?.kind == .wallPhoto)
        #expect(!model.hasMore)
    }

    @Test func anInstanceWithoutTheListShowsTheDocument() async throws {
        let wallId = wall.uuidString.lowercased()
        let source = source { request in
            request.url?.path() == "/api/walls/\(wallId)/docs" ? (200, Data(#"{"cursor":"c","docs":[]}"#.utf8)) : (404, Data())
        }
        let model = GalleryModel()
        await model.load(wall, from: source)
        #expect(model.tiles == nil)
        #expect(model.images.isEmpty)
    }

    @Test func aServerErrorIsShownNotHiddenBehindTheDocument() async {
        let source = source { _ in (503, Data()) }
        let model = GalleryModel()
        await model.load(wall, from: source)
        guard case .failed = model.state else {
            Issue.record("a 503 was not shown")
            return
        }
    }

    @Test func aFailedLoadMoreSaysSoAndADeleteKeepsThePages() async throws {
        let full = "[" + (0..<24).map { tile($0, source: "Uploaded") }.joined(separator: ",") + "]"
        let source = source { request in
            request.url?.query()?.contains("skip=0") == true ? (200, Data(full.utf8)) : (500, Data())
        }
        let model = GalleryModel()
        await model.load(wall, from: source)
        await model.showMore(wall, from: source)
        #expect(model.moreFailure != nil)
        #expect(model.images.count == 24)
        let first = try #require(model.images.first?.id)
        model.remove(first)
        #expect(model.images.count == 23)
    }
}
