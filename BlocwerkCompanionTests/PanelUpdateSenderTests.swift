import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct PanelUpdateSenderTests {
    private typealias Support = PanelPhotoSupport
    private let cells = [PanelCell.centre, Support.right]

    /// A draft with a photo for the centre, and its sender.
    private func prepared(_ service: any PanelUpdateService) throws -> (PanelPhotoDraft, PanelUpdateSender) {
        let store = Support.store()
        let file = try store.add(Support.jpeg())
        var draft = PanelPhotoDraft(wallId: Support.wallId)
        draft.answers = [PanelPhotoAnswer(cell: .centre, file: file, basedOnSha: Support.sha("a"))]
        return (draft, PanelUpdateSender(service: service, store: store, pollDelay: .zero, polls: 2))
    }

    private func run(
        _ status: Int, id: UUID = UUID(), photos: [PanelRunPhoto] = [], picks: [PanelChoice] = []
    ) -> PanelUpdateRun {
        PanelUpdateRun(id: id, status: status, photos: photos, videos: [], picks: picks)
    }

    @Test func sendsTheAnswersAndKeepsEveryOtherPanel() async throws {
        let stub = StubPanelUpdateService(cells: cells)
        let (draft, sender) = try prepared(stub)
        var kept = draft
        try await sender.send(draft, progress: { _ in }, changed: { kept = $0 })
        let photo = try #require(await stub.current.photos.first)
        #expect(photo.fileName == draft.answers[0].file)
        #expect(await stub.started?.choices == [
            PanelChoice(col: 0, row: 0, photoId: photo.photoId), PanelChoice(col: 1, row: 0, photoId: nil),
        ])
        let runId = await stub.current.id
        #expect(kept.runId == runId)
        #expect(kept.answers[0].photoId == photo.photoId)
    }

    @Test func keepingIsSentAsNull() throws {
        let json = try JSONEncoder().encode(PanelStartRequest(choices: [PanelChoice(col: 1, row: 0, photoId: nil)]))
        let text = String(decoding: json, as: UTF8.self)
        #expect(text.contains("\"photoId\":null") && text.contains("\"keepModel\":true"))
    }

    @Test func aPhotoTheInstanceAlreadyHasIsNotSentAgain() async throws {
        let id = UUID()
        let store = Support.store()
        let file = try store.add(Support.jpeg())
        let known = PanelRunPhoto(photoId: UUID(), fileName: file)
        let stub = StubPanelUpdateService(cells: cells, run: run(0, id: id, photos: [known]))
        var draft = PanelPhotoDraft(wallId: Support.wallId, runId: id)
        draft.answers = [PanelPhotoAnswer(cell: .centre, file: file, basedOnSha: nil)]
        try await PanelUpdateSender(service: stub, store: store, pollDelay: .zero)
            .send(draft, progress: { _ in }, changed: { _ in })
        #expect(await stub.uploads.isEmpty)
        #expect(await stub.started?.choices.first?.photoId == known.photoId)
    }

    @Test func somebodyElsesUpdateIsLeftAlone() async throws {
        let stub = StubPanelUpdateService(
            cells: cells, run: run(0, photos: [PanelRunPhoto(photoId: UUID(), fileName: "theirs.jpg")]))
        let (draft, sender) = try prepared(stub)
        await #expect(throws: PanelUpdateError.otherUpdate) {
            try await sender.send(draft, progress: { _ in }, changed: { _ in })
        }
        #expect(await stub.uploads.isEmpty)
        #expect(await stub.started == nil)
    }

    @Test func aRetakenPhotoIsNotLostInAnUpdateThatTakesNoMorePhotos() async throws {
        let id = UUID()
        let stub = StubPanelUpdateService(
            cells: cells, run: run(2, id: id, photos: [PanelRunPhoto(photoId: UUID(), fileName: "before.jpg")]))
        var (draft, sender) = try prepared(stub)
        draft.runId = id
        let unsent = draft
        await #expect(throws: PanelUpdateError.alreadyUsed) {
            try await sender.send(unsent, progress: { _ in }, changed: { _ in })
        }
        #expect(await stub.started == nil)
    }

    @Test func aStartWhoseAnswerGotLostCountsOnce() async throws {
        let id = UUID()
        let photo = UUID()
        let (draft, _) = try prepared(StubPanelUpdateService(cells: cells))
        var own = draft
        own.runId = id
        let picks = [PanelChoice(col: 0, row: 0, photoId: photo), PanelChoice(col: 1, row: 0, photoId: nil)]
        let photos = [PanelRunPhoto(photoId: photo, fileName: draft.answers[0].file)]
        let same = StubPanelUpdateService(cells: cells, run: run(3, id: id, photos: photos, picks: picks))
        try await PanelUpdateSender(service: same, store: Support.store())
            .send(own, progress: { _ in }, changed: { _ in })
        #expect(await same.started == nil)
        // The same run started with another photo for the right panel.
        let other = [picks[0], PanelChoice(col: 1, row: 0, photoId: UUID())]
        let differs = StubPanelUpdateService(cells: cells, run: run(3, id: id, photos: photos, picks: other))
        let sent = own
        await #expect(throws: PanelUpdateError.alreadyUsed) {
            try await PanelUpdateSender(service: differs, store: Support.store())
                .send(sent, progress: { _ in }, changed: { _ in })
        }
    }

    @Test func startingOverIsSaidToTheInstance() async throws {
        let usual = StubPanelUpdateService(cells: [.centre])
        let (draft, sender) = try prepared(usual)
        try await sender.send(draft, progress: { _ in }, changed: { _ in })
        #expect(await usual.started?.fullRevision == false)
        let reset = StubPanelUpdateService(cells: [.centre])
        let (whole, resetting) = try prepared(reset)
        try await resetting.send(whole, startingOver: true, progress: { _ in }, changed: { _ in })
        #expect(await reset.started?.fullRevision == true)
        let json = try JSONEncoder().encode(try #require(await reset.started))
        #expect(String(decoding: json, as: UTF8.self).contains("\"fullRevision\":true"))
    }

    @Test(arguments: [true, false])
    func anUpdateStartedTheOtherWayDoesNotCountAsSent(_ startingOver: Bool) async throws {
        let id = UUID()
        let photo = UUID()
        var (draft, _) = try prepared(StubPanelUpdateService(cells: cells))
        draft.runId = id
        var started = run(
            3, id: id, photos: [PanelRunPhoto(photoId: photo, fileName: draft.answers[0].file)],
            picks: [PanelChoice(col: 0, row: 0, photoId: photo)])
        started.fullRevision = !startingOver
        let stub = StubPanelUpdateService(cells: cells, run: started)
        let own = draft
        await #expect(throws: PanelUpdateError.startedOtherwise) {
            try await PanelUpdateSender(service: stub, store: Support.store())
                .send(own, startingOver: startingOver, progress: { _ in }, changed: { _ in })
        }
    }

    @Test func aPanelTheWallLostIsNotDroppedSilently() async throws {
        let stub = StubPanelUpdateService(cells: [Support.right])
        let (draft, sender) = try prepared(stub)
        await #expect(throws: PanelUpdateError.wallChanged) {
            try await sender.send(draft, progress: { _ in }, changed: { _ in })
        }
        #expect(await stub.started == nil)
    }

    @Test func aRefusedPhotoNamesItsPanel() async throws {
        let (service, _) = http { _ in (200, Data(#"{"photoId":null,"problem":"Too dark."}"#.utf8)) }
        let answer = try await service.upload(runId: UUID(), name: "a.jpg", jpeg: Data([1]))
        #expect(answer.photoId == nil && answer.problem == "Too dark.")
    }

    @Test func callsTheDocumentedRoutes() async throws {
        let run = UUID()
        let photo = UUID()
        let body = #"{"id":"\#(run)","status":0,"photos":[{"photoId":"\#(photo)","fileName":"a.jpg","index":0}],"videos":[],"picks":[{"col":0,"row":0,"photoId":null,"confidence":0}],"error":null,"createdAt":"2026-12-03T10:00:00Z"}"#
        let (service, base) = http { _ in (200, Data(body.utf8)) }
        let begun = try await service.begin(Support.wallId)
        #expect(begun.id == run && begun.photos[0].photoId == photo && begun.picks[0].cell == .centre && !begun.isFresh)
        _ = try await service.upload(runId: run, name: "panel-1.jpg", jpeg: Data([1, 2]))
        try await service.sort(Support.wallId, runId: run)
        try await service.start(Support.wallId, runId: run, PanelStartRequest(choices: []))
        let calls = StubURLProtocol.recorded(for: base)
        let wall = "/api/walls/\(WallPaths.id(Support.wallId))/refresh"
        let id = WallPaths.id(run)
        #expect(calls.map { $0.url?.path() ?? "" } == [wall, "/api/refreshes/\(id)/files", "\(wall)/\(id)/sort", "\(wall)/\(id)/start"])
        #expect(calls.allSatisfy { $0.httpMethod == "POST" })
        #expect(calls[1].url?.query() == "name=panel-1.jpg" && calls[1].httpBody == Data([1, 2]))
    }

    @Test(arguments: [
        (404, "", PanelUpdateError.notAvailable),
        (404, #"{"message":"Not current."}"#, PanelUpdateError.otherUpdate),
        (409, #"{"message":"Wait."}"#, PanelUpdateError.refused("Wait.")),
        (403, "", PanelUpdateError.refused("Only the wall's admins can send panel photos.")),
    ])
    func refusalsAreShown(status: Int, body: String, expected: PanelUpdateError) async {
        let (service, _) = http { _ in (status, Data(body.utf8)) }
        await #expect(throws: expected) { try await service.begin(Support.wallId) }
    }

    private func http(_ handler: @escaping StubURLProtocol.Handler) -> (HTTPPanelUpdateService, URL) {
        let (session, base) = StubURLProtocol.session(handler)
        let client = APIClient(baseURL: base, authorizer: BearerAuthorizer(key: "bwk_test"), session: session)
        return (HTTPPanelUpdateService(client: client), base)
    }
}
