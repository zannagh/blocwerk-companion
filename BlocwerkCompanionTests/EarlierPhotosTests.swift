import Foundation
import Testing
@testable import Blocwerk

/// Removing an earlier wall photo for good, as the device routes have it.
@MainActor
struct EarlierPhotosTests {
    private let wall = UUID()
    private let first = UUID()
    private let second = UUID()

    private func service(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPEarlierPhotoService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        return (HTTPEarlierPhotoService(client: APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_k"), session: session)), base)
    }

    private func row(_ id: UUID, version: Int = 3, removed: Bool = false, todays: Bool = false, endsUndo: Bool = false) -> String {
        """
        {"kind":"panel","id":"\(id)","position":"Left panel","replacedBy":\(version),"until":"2026-12-16T10:00:00+00:00",
        "sha":"\(String(repeating: "a", count: 64))","removedAt":\(removed ? "\"2026-12-20T10:00:00+00:00\"" : "null"),
        "removedBy":null,"isTodays":\(todays),"endsUndoOf":\(endsUndo ? "\"2026-12-30T10:00:00+00:00\"" : "null")}
        """
    }

    private func json(_ rows: String...) -> Data {
        Data("[\(rows.joined(separator: ","))]".utf8)
    }

    /// A server that lists the first photo, and lists it as removed after a DELETE, which it answers with `answer`.
    private func removing(_ answer: (Int, Data)) -> (HTTPEarlierPhotoService, URL) {
        let before = json(row(first))
        let after = json(row(first, removed: true))
        let removals = CallCount()
        return service { request in
            if request.httpMethod == "DELETE" {
                removals.next()
                return answer
            }
            return (200, removals.value == 0 ? before : after)
        }
    }

    @Test func listsThePhotosUnderTheUpdateThatReplacedThem() async throws {
        let body = json(row(first, version: 3), row(second, version: 4, removed: true))
        let (service, base) = service { _ in (200, body) }
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        #expect(model.updates.map { $0.map(\.id) } == [[second], [first]])
        #expect(StubURLProtocol.recorded(for: base).first?.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/earlier-photos")
    }

    @Test func aRemovedPhotoAndTodaysPhotoAreNotAskedAbout() async throws {
        let body = json(row(first, removed: true), row(second, todays: true))
        let (service, base) = service { _ in (200, body) }
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        for photo in try #require(model.photos) {
            await model.ask(photo, with: service)
            #expect(model.asked == nil)
        }
        await model.remove(with: service) {}
        #expect(StubURLProtocol.recorded(for: base).allSatisfy { $0.httpMethod == "GET" })
    }

    /// Another admin confirmed an update while the page was open: the question has the undo warning.
    @Test func theQuestionIsAboutThePhotoAsItIsNow() async throws {
        let before = json(row(first))
        let after = json(row(first, endsUndo: true))
        let reads = CallCount()
        let (service, _) = service { _ in (200, reads.next() == 1 ? before : after) }
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        let shown = try #require(model.photos?.first)
        #expect(shown.endsUndoOf == nil)
        await model.ask(shown, with: service)
        #expect(model.asked?.id == first)
        #expect(model.asked?.endsUndoOf != nil)
    }

    @Test func withoutAFreshListThereIsNoQuestion() async throws {
        let before = json(row(first))
        let gone = json(row(first, removed: true))
        for (status, data) in [(502, Data()), (200, gone), (200, json()), (404, Data())] {
            let reads = CallCount()
            let (service, _) = service { _ in reads.next() == 1 ? (200, before) : (status, data) }
            let model = EarlierPhotosModel(wallId: wall)
            await model.load(from: service)
            await model.ask(try #require(model.photos?.first), with: service)
            #expect(model.asked == nil)
            #expect(!model.isAsking)
            #expect(model.readFailed == (status == 502))
        }
    }

    @Test func aDismissedQuestionRemovesNothing() async throws {
        let (service, base) = removing((200, Data("{\"scanOriginalStays\":false}".utf8)))
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        let photo = try #require(model.photos?.first)
        await model.ask(photo, with: service)
        #expect(model.asked == photo)
        model.dismiss()
        await model.remove(with: service) {}
        #expect(StubURLProtocol.recorded(for: base).allSatisfy { $0.httpMethod == "GET" })
    }

    @Test func aRemovalSaysWhatItDidNotReachAndDropsTheCopies() async throws {
        let (service, base) = removing((200, Data("{\"scanOriginalStays\":true}".utf8)))
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        await model.ask(try #require(model.photos?.first), with: service)
        var forgotten = 0
        await model.remove(with: service) { forgotten += 1 }
        let sent = try #require(StubURLProtocol.recorded(for: base).first { $0.httpMethod == "DELETE" })
        #expect(sent.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/earlier-photos/panel/\(WallPaths.id(first))")
        #expect(forgotten == 1)
        #expect(model.asked == nil)
        #expect(model.photos?.first?.removedAt != nil)
        #expect(model.note == EarlierPhotoText.removed(scanOriginalStays: true))
    }

    @Test func aRefusalKeepsTheQuestionWithItsSentence() async throws {
        let body = json(row(first))
        let (service, _) = service {
            $0.httpMethod == "GET" ? (200, body) : (400, Data("{\"message\":\"An update is not finished.\"}".utf8))
        }
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        await model.ask(try #require(model.photos?.first), with: service)
        var forgotten = 0
        await model.remove(with: service) { forgotten += 1 }
        #expect(model.failure == "An update is not finished.")
        #expect(model.asked != nil)
        #expect(model.note == nil)
        #expect(forgotten == 0)
        #expect(!model.isRemoving)
    }

    @Test func aLostAnswerIsSettledByTheList() async throws {
        let (service, _) = removing((502, Data()))
        let model = EarlierPhotosModel(wallId: wall)
        await model.load(from: service)
        await model.ask(try #require(model.photos?.first), with: service)
        var forgotten = 0
        await model.remove(with: service) { forgotten += 1 }
        #expect(model.asked == nil)
        #expect(model.failure == nil)
        #expect(model.note == EarlierPhotoText.removed(scanOriginalStays: nil))
        #expect(forgotten == 1)
    }

    /// Somebody else removed it meanwhile: 200 with nil, or a 400 while the list already has it as removed.
    @Test func aPhotoThatIsGoneAlreadyIsNoFailure() async throws {
        for answer in [(200, "{\"scanOriginalStays\":null}"), (400, "{\"message\":\"There is no such photo.\"}")] {
            let (service, _) = removing((answer.0, Data(answer.1.utf8)))
            let model = EarlierPhotosModel(wallId: wall)
            await model.load(from: service)
            await model.ask(try #require(model.photos?.first), with: service)
            await model.remove(with: service) {}
            #expect(model.asked == nil)
            #expect(model.failure == nil)
            #expect(model.note == EarlierPhotoText.removed(scanOriginalStays: nil))
        }
    }

    /// An older server, or a reader who is no admin; a new server is seen on the next read.
    @Test func whereItIsNotOfferedThereIsNoCard() async {
        let body = json(row(first))
        for status in [403, 404] {
            let reads = CallCount()
            let (service, _) = service { _ in reads.next() == 1 ? (status, Data()) : (200, body) }
            let model = EarlierPhotosModel(wallId: wall)
            await model.load(from: service)
            #expect(model.photos == nil)
            #expect(model.isNotOffered)
            await model.load(from: service)
            #expect(model.photos?.count == 1)
            #expect(!model.isNotOffered)
        }
    }
}
