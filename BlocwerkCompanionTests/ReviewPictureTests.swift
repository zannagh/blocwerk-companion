import Foundation
import Testing
@testable import Blocwerk

struct ReviewPictureTests {
    @Test func anOldHoldShowsBothPhotosAndAnUnknownSpotWaits() {
        var notFound = ReviewItem(key: "k-1", group: .notFound, suggested: .stillThere)
        notFound.oldHoldId = UUID()
        let pictures = ReviewPicture.of(notFound)
        #expect(pictures.map(\.view) == [.old, .new])
        #expect(pictures[1].isPending)
        notFound.x = 0.4
        #expect(!ReviewPicture.of(notFound)[1].isPending)
    }

    @Test func aDetectionHasNoOldPictureAndThe3DCardsShowTheTexture() {
        #expect(ReviewPicture.of(ReviewItem(key: "n-1", group: .newHold, suggested: .keepNew)).map(\.view) == [.new])
        var removed = ReviewItem(key: "c-1", group: .possiblyRemoved, suggested: .keep)
        removed.oldHoldId = UUID()
        #expect(ReviewPicture.of(removed).map(\.view) == [.old, .new, .model])
    }

    @Test func screenLines() {
        #expect(ReviewCopy.usedBy(["A", "B", "C", "D", "E", "F"]) == "Used by A, B, C, D and 2 more")
        #expect(ReviewCopy.usedBy([]) == nil)
        #expect(ReviewCopy.openLine(1) == "1 item stays open for the look-over after Apply.")
        #expect(ReviewCopy.empty(allAnswered: true) == "Everything is answered. Apply when you are ready.")
    }
}
