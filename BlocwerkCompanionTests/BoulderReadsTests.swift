import Foundation
import Testing
@testable import Blocwerk

/// The reads of zannagh/blocwerk#299: the reader's ratings in the mine document.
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
}
