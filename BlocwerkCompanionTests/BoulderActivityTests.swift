import Foundation
import Testing
@testable import Blocwerk

/// The boulder page's activity: the reader's queued goes above it, × on their own rows, and what it says.
@MainActor
struct BoulderActivityTests {
    private let wall = UUID()
    private let boulder = UUID()

    private func mark(_ action: MarkAction) -> QueuedMark {
        QueuedMark(wallId: wall, boulderId: boulder, action: action)
    }

    private func entry(climbedOn: CalendarDay? = nil, climbedAt: Date? = nil) -> ActivityEntry {
        ActivityEntry(
            id: UUID(), type: "AttemptLogged", userId: nil, userName: "Sam", avatarUrl: nil, boulderId: boulder,
            details: "Send", timestamp: .now, subjectUserId: nil, subjectUserName: nil, climbedOn: climbedOn,
            climbedAt: climbedAt)
    }

    @Test func queuedGoesStandNewestFirstAndOnlyWaitingOnesCanBeTakenBack() {
        let applied = mark(.logAttempt(type: .send, requestId: UUID(), at: .now.addingTimeInterval(-60)))
        let waiting = mark(.logAttempt(type: .flash, requestId: UUID(), at: .now))
        let goes = QueuedGo.goes(in: [applied, mark(.setFavorite(true)), waiting], waiting: [waiting], reader: nil)
        #expect(goes.map(\.id) == [waiting.id, applied.id])
        #expect(goes.map(\.isWaiting) == [true, false])
        #expect(goes.map(\.type) == [.flash, .send])
    }

    @Test func goesOfAnotherAccountOnThisPhoneAreNotTheReaders() {
        let reader = UUID()
        func go(of owner: UUID?) -> QueuedMark {
            QueuedMark(
                wallId: wall, boulderId: boulder, action: .logAttempt(type: .send, requestId: UUID(), at: .now), ownerId: owner)
        }
        let own = go(of: reader)
        let unnamed = go(of: nil)
        let all = [go(of: UUID()), own, unnamed]
        #expect(Set(QueuedGo.goes(in: all, waiting: all, reader: reader).map(\.id)) == [own.id, unnamed.id])
    }

    @Test func aDoubleTapDeletesOneLog() {
        var clock = Date.now
        let taps = DeleteTaps { clock }
        var logs = [UUID(), UUID(), UUID()]
        let rows = logs
        var deleted: [UUID] = []
        /// A tap where the first row stands: it deletes whichever log is there now, by its id.
        func tapFirst() {
            guard let id = logs.first else {
                return
            }
            taps.take {
                deleted.append(id)
                logs.removeAll { $0 == id }
            }
        }
        tapFirst()
        clock += 0.2
        tapFirst()
        #expect(deleted == [rows[0]] && logs == [rows[1], rows[2]])
        // The rows moved once more (the list was read again): the wait starts anew.
        clock += 0.3
        taps.listMoved()
        clock += 0.4
        tapFirst()
        #expect(deleted.count == 1)
        clock += 0.3
        tapFirst()
        #expect(deleted == [rows[0], rows[1]])
    }

    @Test func aDeleteOnItsWayNamesTheGo() {
        let id = UUID()
        #expect(QueuedGo.deletedAttempts(in: [mark(.deleteAttempt(id: id)), mark(.deleteComment(id: UUID()))]) == [id])
    }

    @Test func rowsSayTheDayOfAGoLoggedLater() throws {
        #expect(ActivityText.climbed(entry()) == nil)
        #expect(ActivityText.climbed(entry(climbedOn: CalendarDay("2026-11-28"))) == "climbed Nov 28, 2026")
        let noon = try #require(CalendarDay("2026-11-28")).date
        #expect(ActivityText.climbed(entry(climbedAt: noon)) == "climbed " + ActivityFormat.formatted(noon, "MMM d, yyyy"))
        #expect(ActivityText.climbed(at: noon, loggedAt: noon) == nil)
        #expect(ActivityText.climbed(at: noon, loggedAt: noon.addingTimeInterval(172_800)) != nil)
    }

    @Test func aHiddenMemberHasNoInitial() {
        #expect(AuthorAvatar.initial(of: "A member", isKnown: false) == "")
        #expect(AuthorAvatar.initial(of: "A member", isKnown: true) == "A")
        #expect(AuthorAvatar.initial(of: "Ghost", isKnown: false) == "G" && AuthorAvatar.initial(of: " ", isKnown: true) == "")
    }

    @Test func deletesUseTheDocumentedRoutes() {
        let id = UUID()
        let attempt = MarkRequest(mark(.deleteAttempt(id: id)))
        #expect(attempt.method == "DELETE" && attempt.path == "/api/v1/me/attempts/\(WallPaths.id(id))")
        #expect(MarkRequest(mark(.deleteComment(id: id))).path == "/api/v1/me/comments/\(WallPaths.id(id))")
        // Something already gone counts as deleted; a 404 on a write is still a refusal.
        #expect(HTTPMarkWriter.outcome(status: 404, body: Data(), isDelete: true) == .applied)
        #expect(HTTPMarkWriter.outcome(status: 204, body: Data(), isDelete: true) == .applied)
        #expect(HTTPMarkWriter.outcome(status: 404, body: Data()) != .applied)
    }

    @Test func aWaitingGoCanBeTakenBack() async {
        let queue = MarkQueue(writer: ScriptedMarkWriter([.retry]), file: nil)
        queue.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        let first = mark(.logAttempt(type: .attempt, requestId: UUID(), at: .now))
        let second = mark(.logAttempt(type: .send, requestId: UUID(), at: .now))
        queue.add(first)
        queue.add(second)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(queue.cancel(second.id))
        #expect(queue.entries.map(\.id) == [first.id])
        #expect(!queue.cancel(UUID()))
        queue.discard()
    }

    @Test func readsWhichRowsAreTheReadersAndKeepsThemForOffline() async throws {
        let id = "6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10"
        let body = """
            {"items":[{"id":"8a0d2b70-35a3-4a4f-9a4e-3a7f0d4f2c11","type":"AttemptLogged","userId":"\(id)","userName":"Sam",
              "avatarUrl":"/api/users/\(id)/avatar","boulderId":null,"details":"Send","timestamp":"2026-11-30T10:00:00Z",
              "subjectUserId":null,"subjectUserName":null,"attemptId":"\(id)","climbedOn":"2026-11-28","climbedAt":null},
             {"id":"8a0d2b70-35a3-4a4f-9a4e-3a7f0d4f2c12","type":"CommentAdded","userId":null,"userName":"Ghost",
              "avatarUrl":null,"boulderId":null,"details":null,"timestamp":"2026-11-29T10:00:00Z"}],
             "totalCount":2,"page":0,"pageSize":5}
            """
        let store = ShaFileStore(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
        let (session, base) = StubURLProtocol.session { _ in (200, Data(body.utf8)) }
        let online = HTTPActivityLogService(client: APIClient(baseURL: base, session: session), store: store)
        let page = try await online.boulder(wall, boulderId: boulder, page: 0, pageSize: 5)
        #expect(page.items.map(\.attemptId) == [UUID(uuidString: id), nil])
        #expect(page.items[0].climbedOn == CalendarDay("2026-11-28") && page.items[0].avatarUrl != nil)

        // Nothing listens on port 1 of this machine.
        let nowhere = try #require(URL(string: "http://127.0.0.1:1"))
        let offline = HTTPActivityLogService(
            client: APIClient(baseURL: nowhere, session: URLSession(configuration: .ephemeral)), store: store)
        let saved = try await offline.boulder(wall, boulderId: boulder, page: 0, pageSize: 5)
        #expect(saved.items == page.items && saved.isSaved && !page.isSaved)
        await #expect(throws: URLError.self) {
            try await offline.boulder(wall, boulderId: UUID(), page: 0, pageSize: 5)
        }
    }

    @Test func aRefreshStaysOnTheOpenPageUntilADeleteEmptiesIt() async {
        let log = CountedActivityLog(total: 11)
        let model = ActivityLogModel(wallId: wall, boulderId: boulder, pageSize: 5)
        await model.refresh(from: log)
        #expect(model.current?.page == 0)
        await model.load(page: 2, from: log)
        await model.refresh(from: log)
        #expect(model.current?.page == 2 && model.current?.items.count == 1)
        await log.removeOne()
        await model.refresh(from: log)
        #expect(model.current?.page == 1 && model.current?.items.count == 5)
    }
}
