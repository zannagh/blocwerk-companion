import Foundation
import Testing
@testable import Blocwerk

/// A gym section's feed: followed only where the instance has one, and its events reload the section's pages.
@MainActor
struct LiveSectionTests {
    private func served(_ minor: Int) -> ServedContract {
        ServedContract(current: ContractVersion(major: 1, minor: minor), oldest: ContractVersion(major: 1, minor: 0))
    }

    @Test func anOlderInstanceIsNotAsked() {
        #expect(!LiveSectionModifier.key(identity: "a", isActive: true, served: served(22)).shouldFollow)
        #expect(!LiveSectionModifier.key(identity: "a", isActive: true, served: nil).shouldFollow)
        #expect(LiveSectionModifier.key(identity: "a", isActive: true, served: served(23)).shouldFollow)
        #expect(!LiveSectionModifier.key(identity: "a", isActive: false, served: served(23)).shouldFollow)
    }

    @Test(arguments: ["discussion.changed", "comment.added", "comment.deleted", "boulder.stats"])
    func aSectionsEventReloadsIt(kind: String) async throws {
        let center = WallLiveCenter()
        center.debounce = .zero
        let section = UUID()
        let feed = FakeFeed(changes: [.success(FakeFeed.page([kind], next: "1"))])
        let following = Task { await center.follow(section, feed: feed, from: nil) }
        for _ in 0..<100 where center.revision(of: section) == 0 {
            try await Task.sleep(for: .milliseconds(20))
        }
        following.cancel()
        #expect(center.revision(of: section) == 1)
    }
}
