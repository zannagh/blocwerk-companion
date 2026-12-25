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
        // The answer still has them, as one from before the removal would.
        await model.remove(sha: sha, wall, from: source)
        #expect(model.images.map(\.sha) == [other])
    }

    /// One wall's list as the instance has it now, and the photos it was told to remove.
    private func instance(_ lists: [String], delete: (Int, String) = (200, #"{"scanOriginalStays":false}"#)) -> (HTTPEarlierPhotoService, URL) {
        let reads = CallCount()
        let (session, base) = StubURLProtocol.session { request in
            if request.httpMethod == "DELETE" {
                return (delete.0, Data(delete.1.utf8))
            }
            let read = reads.next()
            let body = lists[min(read, lists.count) - 1]
            return body.isEmpty ? (502, Data()) : (200, Data(body.utf8))
        }
        return (HTTPEarlierPhotoService(client: APIClient(baseURL: base, session: session)), base)
    }

    private func entry(_ id: UUID, _ sha: String, position: String, until: String, removed: Bool = false, endsUndo: Bool = false) -> String {
        """
        {"kind":"panel","id":"\(id)","position":"\(position)","replacedBy":3,"until":"\(until)T10:00:00+00:00","sha":"\(sha)",
        "removedAt":\(removed ? "\"2026-12-20T10:00:00+00:00\"" : "null"),"removedBy":null,"isTodays":false,
        "endsUndoOf":\(endsUndo ? "\"2026-12-30T10:00:00+00:00\"" : "null")}
        """
    }

    private func removed(at base: URL) -> [String] {
        StubURLProtocol.recorded(for: base).filter { $0.httpMethod == "DELETE" }.compactMap { $0.url?.lastPathComponent }
    }

    /// Another photo has the open one's place and day; the open one's picture stands under another place and day, and the
    /// list comes in another order when it is read again.
    @Test func whatIsRemovedIsThePictureThatWasOpen() async throws {
        let (mine, others) = (UUID(), UUID())
        let decoy = entry(others, other, position: "Whole wall", until: "2026-10-04")
        let open = entry(mine, sha, position: "Left panel", until: "2026-06-08", endsUndo: true)
        let (service, base) = instance(["[\(decoy),\(open)]", "[\(open),\(decoy)]"])
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        await model.ask(try #require(model.removable(tile(sha, .resetPhoto))), with: service)
        #expect(model.asked?.id == mine && model.asked?.sha == sha)
        #expect(model.asked?.endsUndoOf != nil, "the question would not say that the undo ends")
        await model.remove(with: service) {}
        #expect(model.asked == nil && model.note != nil)
        #expect(removed(at: base) == [WallPaths.id(mine)])
    }

    /// The entry has another picture by the time it is read again: no question, nothing removed.
    @Test func anotherPictureUnderTheSameIdIsNotAskedAbout() async throws {
        let id = UUID()
        let (service, base) = instance([sha, other].map { "[\(entry(id, $0, position: "Left panel", until: "2026-06-08"))]" })
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        await model.ask(try #require(model.removable(tile(sha, .resetPhoto))), with: service)
        #expect(model.asked == nil)
        await model.remove(with: service) {}
        #expect(removed(at: base).isEmpty)
    }

    /// The lightbox was closed, or swiped on, while the list was read again: no question turns up later.
    @Test func aCancelledQuestionIsNotAsked() async throws {
        let (service, _) = instance(["[\(entry(UUID(), sha, position: "Left panel", until: "2026-06-08"))]"])
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        let photo = try #require(model.removable(tile(sha, .resetPhoto)))
        let asking = Task { await model.ask(photo, with: service) }
        asking.cancel()
        await asking.value
        #expect(model.asked == nil && !model.isAsking)
    }

    /// Neither the answer nor the list came: nothing says it is removed, and asking again removes the same photo.
    @Test func withoutAnAnswerItIsNotSaidToBeRemoved() async throws {
        let id = UUID()
        let list = "[\(entry(id, sha, position: "Left panel", until: "2026-06-08"))]"
        let (service, base) = instance([list, list, "", list, list], delete: (502, ""))
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        await model.ask(try #require(model.removable(tile(sha, .resetPhoto))), with: service)
        var forgotten = 0
        for _ in 0..<2 {
            await model.remove(with: service) { forgotten += 1 }
            #expect(model.note == nil && model.failure != nil && model.asked?.id == id)
        }
        #expect(forgotten == 0)
        #expect(removed(at: base) == [WallPaths.id(id), WallPaths.id(id)])
        #expect(model.removable(tile(sha, .resetPhoto)) != nil)
    }

    /// The question's words are the lightbox's own.
    @Test func theQuestionNamesThePhotoAsTheLightboxDoes() {
        let image = tile(sha, .resetPhoto)
        #expect(image.titleAndDate == "Earlier photo, \(GalleryFormat.dateTime(image.capturedAt))")
    }
}
