import Foundation
import Testing
@testable import Blocwerk

struct SSEParserTests {
    private func parse(_ text: String) -> ([SSEEvent], SSEParser) {
        var lines = SSELineReader()
        var parser = SSEParser()
        var events: [SSEEvent] = []
        for byte in Array(text.utf8) {
            if let line = lines.feed(byte), let event = parser.feed(line) {
                events.append(event)
            }
        }
        return (events, parser)
    }

    @Test func readsTheServersEvents() {
        let (events, parser) = parse(
            "id: 1.2.3\ndata: {\"kind\":\"comment.added\"}\n\n: keep-alive\n\nevent: resync\nid: 1.2.9\ndata: {}\n\nevent: bye\ndata: {\"reason\":\"lifetime\"}\n\n")
        #expect(events.map(\.type) == ["message", "resync", "bye"])
        #expect(events[0].id == "1.2.3" && events[0].data == #"{"kind":"comment.added"}"#)
        #expect(events[1].id == "1.2.9")
        #expect(events[2].id == "1.2.9")
        #expect(parser.lastEventId == "1.2.9")
    }

    @Test func joinsDataLinesAndHandlesCRLF() {
        let (events, _) = parse("data:first\r\ndata: second\r\n\r\n")
        #expect(events == [SSEEvent(type: "message", id: nil, data: "first\nsecond")])
    }

    @Test func dropsEventsWithoutData() {
        let (events, _) = parse("event: bye\n\nid: 7\n\n")
        #expect(events.isEmpty)
    }

    @Test func keepsBlankLines() {
        var lines = SSELineReader()
        let found = Array("a\n\nb\r\n".utf8).compactMap { lines.feed($0) }
        #expect(found == ["a", "", "b"])
    }

    private static let kinds: [(String, FeedFollowUp)] = [
        ("comment.added", .refetchIndex),
        ("hold.changed", .refetchIndex),
        ("boulder.changed", [.refetchIndex, .refetchMine]),
        ("tick.mine", .refetchMine),
        ("favorite.changed", .refetchMine),
        ("wall.resync", .resync),
        ("rating.mine", .refetchMine),
        ("user.profile", []),
    ]

    @Test(arguments: kinds)
    func followsUpByKind(kind: String, expected: FeedFollowUp) {
        #expect(FeedFollowUp.of(kind: kind) == expected)
    }

    @Test func anUnreadableEnvelopeResyncs() {
        #expect(WallFollower.followUp(of: SSEEvent(data: "not json")) == .resync)
        let v2 = #"{"v":2,"cursor":"1.1.1","kind":"comment.added"}"#
        #expect(WallFollower.followUp(of: SSEEvent(data: v2)) == .resync)
        let v1 = #"{"v":1,"cursor":"1.1.1","kind":"comment.added"}"#
        #expect(WallFollower.followUp(of: SSEEvent(data: v1)) == .refetchIndex)
    }

    @Test func delaysFollowTheOfflineClient() {
        #expect(ReconnectDelays.network(failures: 1, jitter: 0) == .seconds(2.5))
        #expect(ReconnectDelays.network(failures: 2, jitter: 0.5) == .seconds(30))
        #expect(ReconnectDelays.network(failures: 9, jitter: 0.5) == .seconds(120))
        #expect(ReconnectDelays.streamRefused(failures: 4, jitter: 0) == .seconds(300))
        #expect(ReconnectDelays.retryAfter(seconds: nil, jitter: 0) == .seconds(5))
        #expect(ReconnectDelays.retryAfter(seconds: 30, jitter: 1) == .seconds(36))
        #expect(ReconnectDelays.bye(jitter: 0.5) == .seconds(1.5))
    }
}
