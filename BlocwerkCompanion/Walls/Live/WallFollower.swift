import Foundation

/// Keeps one wall current while its page is open, as the offline client's sync loop: catch up through `/changes`,
/// then listen to the stream; on a `bye` reconnect after a short spread, on a failure back off and poll `/changes`
/// meanwhile. Each event becomes a follow-up (which documents to fetch again); the documents themselves are fetched
/// by the page. Ends when cancelled or refused (signed out, not the reader's wall any more).
struct WallFollower: Sendable {
    let wallId: UUID
    let feed: any WallFeedSource
    let report: @Sendable (FeedFollowUp) async -> Void
    var wait: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    var jitter: @Sendable () -> Double = { Double.random(in: 0..<1) }

    /// Follows from `cursor` (the docs index's, so nothing already in the documents is fetched again).
    func run(from cursor: String?) async {
        var state = FollowState(cursor: cursor)
        while !Task.isCancelled {
            do {
                state.changesAnswered = false
                try await catchUp(&state)
                try await listen(&state)
            } catch is CancellationError {
                return
            } catch let error as FeedError {
                guard await recover(from: error, state: &state) else {
                    return
                }
            } catch {
                return
            }
        }
    }

    /// Up to eight pages, each applied before the next.
    private func catchUp(_ state: inout FollowState) async throws {
        for _ in 0..<8 {
            let page = try await feed.changes(wallId: wallId, after: state.cursor)
            state.reached()
            let followUp = page.resync ? .resync : page.events.reduce(FeedFollowUp()) { $0.union(.of(kind: $1.kind)) }
            state.cursor = page.next
            if !followUp.isEmpty {
                await report(followUp)
            }
            if !page.more {
                return
            }
        }
    }

    /// The stream until the server closes it; then a reconnect after the bye spread.
    private func listen(_ state: inout FollowState) async throws {
        state.delivered = false
        for try await event in feed.stream(wallId: wallId, after: state.cursor) {
            try Task.checkCancellation()
            state.delivered = true
            state.refusedStreams = 0
            if let id = event.id {
                state.cursor = id
            }
            switch event.type {
            case "resync": await report(.resync)
            case "bye": break
            default: await report(Self.followUp(of: event))
            }
        }
        guard state.delivered else {
            // Closed before saying anything (a proxy that cuts streams): back off as for a refused stream.
            throw FeedError.http(0)
        }
        try await wait(ReconnectDelays.bye(jitter: jitter()))
    }

    /// Waits as the failure asks; false when following must stop.
    private func recover(from error: FeedError, state: inout FollowState) async -> Bool {
        do {
            switch error {
            case .refused:
                return false
            case .rateLimited(let seconds):
                try await wait(ReconnectDelays.retryAfter(seconds: seconds, jitter: jitter()))
            case .network where state.delivered:
                // A stream that worked and broke: reconnect soon, once; the catch-up fills the gap. If that fails
                // too, the next round backs off.
                state.delivered = false
                try await wait(ReconnectDelays.bye(jitter: jitter()))
            case .network, .http:
                try await waitPolling(after: error, state: &state)
            }
            return true
        } catch {
            return false
        }
    }

    /// The stream failed before it delivered: wait (network back-off, or the refused-stream steps when `/changes`
    /// answered), polling `/changes` meanwhile so the page still updates.
    private func waitPolling(after error: FeedError, state: inout FollowState) async throws {
        let delay: Duration
        if state.changesAnswered {
            state.refusedStreams += 1
            delay = ReconnectDelays.streamRefused(failures: state.refusedStreams, jitter: jitter())
        } else {
            state.networkFailures += 1
            delay = ReconnectDelays.network(failures: state.networkFailures, jitter: jitter())
        }
        var left = delay
        while left > .zero {
            let step = min(left, ReconnectDelays.poll)
            try await wait(step)
            left -= step
            if left > .zero {
                try? await catchUp(&state)
            }
        }
        state.changesAnswered = false
    }

    static func followUp(of event: SSEEvent) -> FeedFollowUp {
        guard let envelope = try? DocumentDecoder.decode(FeedEnvelope.self, from: Data(event.data.utf8)) else {
            // An envelope this app cannot read: fetch everything rather than miss a change.
            return .resync
        }
        return envelope.v == 1 ? .of(kind: envelope.kind) : .resync
    }
}
