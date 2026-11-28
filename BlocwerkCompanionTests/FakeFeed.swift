import Foundation
import Synchronization
@testable import Blocwerk

/// A scripted feed: each `changes` call takes the next answer, each `stream` call the next script (its events,
/// then how it ends). Calls past the scripts fail as the network does.
final class FakeFeed: WallFeedSource, Sendable {
    struct StreamScript: Sendable {
        var events: [SSEEvent] = []
        var failure: FeedError?
    }

    private let changeAnswers: Mutex<[Result<FeedChanges, FeedError>]>
    private let streams: Mutex<[StreamScript]>
    let afters = Mutex<[String?]>([])

    init(changes: [Result<FeedChanges, FeedError>], streams: [StreamScript] = []) {
        changeAnswers = Mutex(changes)
        self.streams = Mutex(streams)
    }

    static func page(_ kinds: [String] = [], next: String, resync: Bool = false, more: Bool = false) -> FeedChanges {
        FeedChanges(
            events: kinds.map { FeedEnvelope(v: 1, cursor: next, wallId: nil, boulderId: nil, kind: $0, entityId: nil, tombstone: nil) },
            next: next, resync: resync, more: more)
    }

    func changes(wallId: UUID, after: String?) async throws(FeedError) -> FeedChanges {
        afters.withLock { $0.append(after) }
        let answer = changeAnswers.withLock { $0.isEmpty ? nil : $0.removeFirst() }
        guard let answer else {
            throw .network
        }
        return try answer.get()
    }

    func myChanges(after: String?) async throws(FeedError) -> FeedChanges {
        try await changes(wallId: UUID(), after: after)
    }

    func stream(wallId: UUID, after: String?) -> AsyncThrowingStream<SSEEvent, any Error> {
        let script = streams.withLock { $0.isEmpty ? StreamScript(failure: .network) : $0.removeFirst() }
        return AsyncThrowingStream { continuation in
            for event in script.events {
                continuation.yield(event)
            }
            continuation.finish(throwing: script.failure)
        }
    }
}
