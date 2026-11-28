import Foundation
import Testing
@testable import Blocwerk

@MainActor
struct WallLiveCenterTests {
    @Test func aBurstOfEventsCostsOneReload() async throws {
        let center = WallLiveCenter()
        center.debounce = .milliseconds(20)
        let wall = UUID()
        center.received(.refetchIndex, for: wall)
        center.received(.refetchMine, for: wall)
        center.received([], for: UUID())
        try await Task.sleep(for: .milliseconds(200))
        #expect(center.revision(of: wall) == 1)
        #expect(center.revisions.count == 1)
    }

    @Test func ownRowsReloadTheirWallsAndTheList() async throws {
        let center = WallLiveCenter()
        center.debounce = .zero
        let wall = UUID()
        let mark = FeedEnvelope(v: 1, cursor: "1", wallId: wall, boulderId: nil, kind: "tick.mine", entityId: nil, tombstone: nil)
        let walls = FeedEnvelope(v: 1, cursor: "2", wallId: nil, boulderId: nil, kind: "walls.changed", entityId: nil, tombstone: nil)
        MineChangesPoll.apply(FeedChanges(events: [mark, walls], next: "2", resync: false, more: false), to: center)
        try await Task.sleep(for: .milliseconds(100))
        #expect(center.revision(of: wall) == 1)
        #expect(center.listRevision == 1)
        MineChangesPoll.apply(FakeFeed.page(next: "3", resync: true), to: center)
        #expect(center.revision(of: wall) == 2)
        #expect(center.listRevision == 2)
    }

    @Test func theFirstPollOnlyLearnsTheCursor() async throws {
        let defaults = try #require(UserDefaults(suiteName: "poll-\(UUID().uuidString)"))
        let center = WallLiveCenter()
        center.debounce = .zero
        let feed = FakeFeed(changes: [
            .success(FakeFeed.page(["walls.changed"], next: "a")),
            .success(FakeFeed.page(["walls.changed"], next: "b")),
        ])
        let poll = MineChangesPoll(feed: feed, partition: "p", defaults: defaults)
        await poll.poll(into: center)
        #expect(center.listRevision == 0)
        await poll.poll(into: center)
        #expect(center.listRevision == 1)
        #expect(feed.afters.withLock { $0 } == [nil, "a"])
        #expect(defaults.string(forKey: "meChangesCursor-p") == "b")
    }

    @Test func aResyncReachesWallsNeverBumped() {
        let center = WallLiveCenter()
        let open = UUID()
        #expect(center.revision(of: open) == 0)
        center.bumpAll()
        #expect(center.revision(of: open) == 1)
        center.bump(open)
        #expect(center.revision(of: open) == 2)
    }

    @Test func aRefusedFollowerIsDroppedAndAnotherStarts() async throws {
        let center = WallLiveCenter()
        let wall = UUID()
        let refused = FakeFeed(changes: [.failure(.refused(403))])
        let first = Task { await center.follow(wall, feed: refused, from: "a") }
        try await Task.sleep(for: .milliseconds(100))
        #expect(center.isLive[wall] == false)
        let working = FakeFeed(changes: [.success(FakeFeed.page(next: "b"))], streams: [.init(events: [
            SSEEvent(type: "message", id: "c", data: #"{"v":1,"cursor":"c","kind":"hold.changed"}"#),
        ])])
        let second = Task { await center.follow(wall, feed: working, from: "b") }
        try await Task.sleep(for: .milliseconds(100))
        #expect(working.afters.withLock { $0 }.first == "b")
        first.cancel()
        try await Task.sleep(for: .milliseconds(50))
        second.cancel()
    }
}
