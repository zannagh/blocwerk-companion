import Foundation
import Testing
@testable import Blocwerk

struct WallFollowerTests {
    /// Runs a follower whose waits are recorded; the wait number `stopAt` ends it (as cancelling would).
    private func run(_ feed: FakeFeed, stopAt: Int, from cursor: String? = "start") async -> ([FeedFollowUp], [Duration]) {
        let reports = Recorder<FeedFollowUp>()
        let waits = Recorder<Duration>()
        var follower = WallFollower(wallId: UUID(), feed: feed) { _ = reports.add($0) }
        follower.jitter = { 0 }
        follower.wait = { duration in
            if waits.add(duration) >= stopAt {
                throw CancellationError()
            }
        }
        await follower.run(from: cursor)
        return (reports.all, waits.all)
    }

    private static func message(_ kind: String, id: String) -> SSEEvent {
        SSEEvent(type: "message", id: id, data: #"{"v":1,"cursor":"\#(id)","kind":"\#(kind)"}"#)
    }

    @Test func catchesUpThenListensAndReconnectsAfterBye() async {
        let feed = FakeFeed(
            changes: [.success(FakeFeed.page(["comment.added"], next: "c1"))],
            streams: [.init(events: [Self.message("tick.mine", id: "c2"), SSEEvent(type: "bye", id: "c3", data: "{}")])])
        let (reports, waits) = await run(feed, stopAt: 1)
        #expect(reports == [.refetchIndex, .refetchMine])
        #expect(waits == [.zero])
        #expect(feed.afters.withLock { $0 } == ["start"])
    }

    @Test func aResyncPageAsksForEverything() async {
        let feed = FakeFeed(
            changes: [.success(FakeFeed.page(next: "r", resync: true))],
            streams: [.init(events: [SSEEvent(type: "resync", id: "r2", data: "{}")])])
        let (reports, _) = await run(feed, stopAt: 1)
        #expect(reports == [.resync, .resync])
    }

    @Test func followsFullPagesAtOnce() async {
        let feed = FakeFeed(changes: [
            .success(FakeFeed.page(["hold.changed"], next: "p1", more: true)),
            .success(FakeFeed.page([], next: "p2")),
        ], streams: [.init(events: [SSEEvent(type: "bye", id: "p2", data: "{}")])])
        _ = await run(feed, stopAt: 1)
        #expect(feed.afters.withLock { $0 } == ["start", "p1"])
    }

    @Test func backsOffOnNetworkFailures() async {
        let feed = FakeFeed(changes: [])
        let (_, waits) = await run(feed, stopAt: 3)
        // 5 s, 30 s and 120 s at jitter 0 (×0.5); the third is spent in 20 s steps, polling between them.
        #expect(waits == [.seconds(2.5), .seconds(15), .seconds(20)])
    }

    @Test func pollsWhileAStreamIsRefused() async {
        let feed = FakeFeed(changes: [.success(FakeFeed.page(next: "a"))], streams: [.init()])
        let (_, waits) = await run(feed, stopAt: 2)
        #expect(waits == [.seconds(20), .seconds(10)])
        #expect(feed.afters.withLock { $0 } == ["start", "a"])
    }

    @Test func waitsAsARateLimitSays() async {
        let feed = FakeFeed(changes: [.failure(.rateLimited(30))])
        let (_, waits) = await run(feed, stopAt: 1)
        #expect(waits == [.seconds(30)])
    }

    @Test func stopsWhenRefused() async {
        let feed = FakeFeed(changes: [.failure(.refused(403))])
        let (reports, waits) = await run(feed, stopAt: 1)
        #expect(reports.isEmpty && waits.isEmpty)
    }

    @Test func aBrokenStreamReconnectsSoon() async {
        let feed = FakeFeed(
            changes: [.success(FakeFeed.page(next: "a"))],
            streams: [.init(events: [Self.message("hold.changed", id: "b")], failure: .network)])
        let (reports, waits) = await run(feed, stopAt: 1)
        #expect(reports == [.refetchIndex])
        #expect(waits == [.zero])
    }

    @Test func aBrokenStreamWithAFailingCatchUpBacksOff() async {
        // The stream delivers, then the network goes: one quick reconnect, then the back-off, never a storm.
        let feed = FakeFeed(
            changes: [.success(FakeFeed.page(next: "a"))],
            streams: [.init(events: [Self.message("hold.changed", id: "b")], failure: .network)])
        let (_, waits) = await run(feed, stopAt: 4)
        #expect(waits == [.zero, .seconds(2.5), .seconds(15), .seconds(20)])
    }
}
