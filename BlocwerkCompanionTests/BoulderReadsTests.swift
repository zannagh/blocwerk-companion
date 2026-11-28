import Foundation
import Testing
@testable import Blocwerk

/// The reads of zannagh/blocwerk#299: the reader's ratings in the mine document, everyone's goes on a boulder.
@MainActor
struct BoulderReadsTests {
    private let wall = UUID()
    private let boulder = UUID()

    private func mine(_ ratingsJSON: String?) throws -> MineMarks {
        let ratings = ratingsJSON.map { #","ratings":\#($0)"# } ?? ""
        let json = #"{"v":1,"wallId":"\#(WallPaths.id(wall))","partition":"u-x","cursor":"1","ticks":[],"favourites":[]\#(ratings)}"#
        return MineMarks(document: try DocumentDecoder.decode(MineDocument.self, from: Data(json.utf8)))
    }

    @Test func readsTheOwnRatingFromTheMineDocument() throws {
        let marks = try mine(#"[{"boulderId":"\#(WallPaths.id(boulder))","stars":4}]"#)
        #expect(marks.knowsRatings && marks.rating(for: boulder) == 4)
        #expect(marks.applying([]).rating(for: boulder) == 4)
        let older = try mine(nil)
        #expect(!older.knowsRatings && older.rating(for: boulder) == nil)
    }

    @Test func aWaitingRatingShowsOverTheInstancesOne() async throws {
        let marks = try mine(#"[{"boulderId":"\#(WallPaths.id(boulder))","stars":2}]"#)
        let queue = MarkQueue(writer: ScriptedMarkWriter([.retry]), file: nil)
        queue.wait = { _ in try await Task.sleep(for: .seconds(60)) }
        #expect(queue.rating(for: boulder, mine: marks) == 2)
        queue.add(QueuedMark(wallId: wall, boulderId: boulder, action: .setRating(stars: 5)))
        #expect(queue.rating(for: boulder, mine: marks) == 5)
        queue.discard()
        // Without ratings from the instance (an older server) the one this iPhone confirmed is used.
        #expect(queue.rating(for: boulder, mine: try mine(nil)) == nil)
    }

    @Test func historyListsEveryoneWithDeleteOnOwnRows() {
        let own = BoulderLogEntry(id: UUID(), userId: UUID(), userName: "Alex", type: "Send", timestamp: .now.addingTimeInterval(-60), mine: true)
        let other = BoulderLogEntry(id: UUID(), userId: UUID(), userName: "Cora", type: "Flash", timestamp: .now.addingTimeInterval(-120), mine: false)
        let gone = BoulderLogEntry(id: UUID(), userId: UUID(), userName: "Alex", type: "Attempt", timestamp: .now.addingTimeInterval(-180), mine: true)
        let waiting = [
            QueuedMark(wallId: wall, boulderId: boulder, action: .logAttempt(type: .attempt, requestId: UUID(), at: .now)),
            QueuedMark(wallId: wall, boulderId: boulder, action: .deleteAttempt(id: gone.id)),
        ]
        let entries = HistoryEntry.merge(everyone: [own, other, gone], waiting: waiting)
        #expect(entries.map(\.who) == ["You", "You", "Cora"])
        #expect(entries.map(\.isWaiting) == [true, false, false])
        #expect(entries.map(\.canDelete) == [true, true, false])
    }

    @Test func readsEveryonesLogAndSaysWhenItCannot() async throws {
        let body = """
            [{"id":"6f1c1a52-6d55-4bb4-9b39-1f0f7d1b8a10","userId":null,"userName":"Cora","type":"Flash",
              "timestamp":"2026-11-28T05:01:02+00:00","mine":false}]
            """
        let (session, base) = StubURLProtocol.session { request in
            request.url?.path().hasSuffix("/attempts") == true && request.url?.path().contains("/v1/walls/") == true
                ? (200, Data(body.utf8)) : (404, Data())
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        let http = HTTPWallDataSource(client: APIClient(baseURL: base, session: session), store: ShaFileStore(folder: folder))
        let log = try #require(await http.boulderLog(wallId: wall, boulderId: boulder))
        #expect(log.map(\.userName) == ["Cora"] && log[0].ascent == .flash)
        let request = try #require(StubURLProtocol.recorded(for: base).first)
        #expect(request.url?.path() == "/api/v1/walls/\(WallPaths.id(wall))/boulders/\(WallPaths.id(boulder))/attempts")

        let (refusing, refusingBase) = StubURLProtocol.session { _ in (404, Data()) }
        let older = HTTPWallDataSource(
            client: APIClient(baseURL: refusingBase, session: refusing), store: ShaFileStore(folder: folder))
        #expect(await older.boulderLog(wallId: wall, boulderId: boulder) == nil)
    }
}
