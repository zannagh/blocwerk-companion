import Foundation
import Testing
@testable import Blocwerk

/// Removing an earlier photo from the gallery's lightbox: which tiles offer it, and what leaves the grid.
@MainActor
struct GalleryEarlierPhotoTests {
    private let wall = UUID()
    private let sha = String(repeating: "a", count: 64)
    private let other = String(repeating: "b", count: 64)

    private func tile(_ sha: String?, _ source: GallerySource?) -> GalleryDocumentImage {
        GalleryDocumentImage(
            id: UUID(), sha: sha, type: "image/jpeg", bytes: 1, caption: nil, capturedAt: .now, source: source)
    }

    /// A model that has read a list with one photo of this hash.
    private func earlier(removed: Bool = false, todays: Bool = false) async -> EarlierPhotosModel {
        let body = """
        [{"kind":"reset","id":"\(UUID())","position":"Whole wall","replacedBy":3,"until":"2026-12-16T10:00:00+00:00","sha":"\(sha)",
        "removedAt":\(removed ? "\"2026-12-20T10:00:00+00:00\"" : "null"),"removedBy":null,"isTodays":\(todays),"endsUndoOf":null}]
        """
        let (session, base) = StubURLProtocol.session { _ in (200, Data(body.utf8)) }
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: HTTPEarlierPhotoService(client: APIClient(baseURL: base, session: session)))
        return model
    }

    @Test func onlyAnEarlierPhotoOfTheListIsOffered() async {
        let model = await earlier()
        #expect(model.removable(tile(sha, .resetPhoto))?.position == "Whole wall")
        #expect(model.removable(tile(other, .resetPhoto)) == nil)
        #expect(model.removable(tile(nil, .resetPhoto)) == nil)
        for source in [GallerySource.uploaded, .wallPhoto, nil] {
            #expect(model.removable(tile(sha, source)) == nil)
        }
    }

    @Test func aRemovedPhotoAndTodaysPhotoAreNotOffered() async {
        #expect(await earlier(removed: true).removable(tile(sha, .resetPhoto)) == nil)
        #expect(await earlier(todays: true).removable(tile(sha, .resetPhoto)) == nil)
    }

    @Test func theSamePictureLeavesTheGridEverywhere() async throws {
        let rows = [("ResetPhoto", sha), ("Uploaded", sha), ("Uploaded", other)].map { source, sha in
            """
            {"id":"\(UUID())","source":"\(source)","contentType":"image/jpeg","sizeBytes":1,"caption":null,
            "capturedAt":"2026-11-01T10:00:00+00:00","sha":"\(sha)"}
            """
        }
        let (session, base) = StubURLProtocol.session { _ in (200, Data("[\(rows.joined(separator: ","))]".utf8)) }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let source = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        let model = GalleryModel()
        await model.load(wall, from: source)
        try #require(model.images.count == 3)
        model.remove(sha: sha)
        #expect(model.images.map(\.sha) == [other])
    }
}
