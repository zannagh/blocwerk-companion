import Foundation
import Testing
@testable import Blocwerk

/// Names the server sends since 1.6 and 1.7: each has the web's words, not the ones for an unknown name.
@MainActor
struct ServerWordsTests {
    @Test(arguments: [
        ("WallMadePublic", "Sam made the wall public"), ("WallMadePrivate", "Sam made the wall private"),
        ("VisitorLeaderboardShown", "Sam showed the leaderboard to visitors"),
        ("VisitorLeaderboardHidden", "Sam hid the leaderboard from visitors"),
    ])
    func aWallOpenedToVisitorsSaysSo(type: String, line: String) {
        let entry = ActivityEntry(
            id: UUID(), type: type, userId: UUID(), userName: "Sam", avatarUrl: nil, boulderId: nil, details: nil,
            timestamp: .now, subjectUserId: nil, subjectUserName: nil)
        #expect(ActivityText.wallLine(entry) == line)
        #expect(ActivityText.chip(type) == "Wall")
        #expect(ActivityText.tone(type) == nil)
    }

    @Test func aDetectionLeftOutOnAMarkerSaysWhichMarker() {
        #expect(ReviewCopy.discardReason("OnMarkerInNewPhoto") == "it sits on a marker")
        #expect(ReviewCopy.discardReason("OnMarker") == "a marker was or is on this spot")
        #expect(ReviewCopy.discardReason("SomethingNewer") == "the reason was not recorded")
    }
}
