import Foundation
import Observation

/// Turns the feed into reloads. Each wall has a revision a page reloads on, and the wall list has its own; a
/// follow-up bumps them after a short debounce, so a burst of events costs one refetch. Documents come from disk by
/// sha, so a reload fetches only the index, the marks and what changed.
@MainActor
@Observable
final class WallLiveCenter {
    private(set) var revisions: [UUID: Int] = [:]
    private(set) var listRevision = 0
    /// Resyncs of the reader's own rows: added to every wall's revision, so walls not bumped before reload too.
    private(set) var resyncs = 0
    /// Whether a wall's stream or catch-up answered last time (the page shows it as live).
    private(set) var isLive: [UUID: Bool] = [:]

    @ObservationIgnored private var pending: [UUID: Task<Void, Never>] = [:]
    @ObservationIgnored private var followers: [UUID: Follower] = [:]
    @ObservationIgnored var debounce: Duration = .milliseconds(800)

    func revision(of wallId: UUID) -> Int {
        (revisions[wallId] ?? 0) + resyncs
    }

    /// Follows a wall until the caller is cancelled (the page closed, the app went to the background). Pages of
    /// one wall share one follower, so a boulder page over its wall page opens no second stream.
    func follow(_ wallId: UUID, feed: any WallFeedSource, from cursor: String?) async {
        if let users = followers[wallId]?.users {
            followers[wallId]?.users = users + 1
        } else {
            let follower = WallFollower(wallId: wallId, feed: feed) { [weak self] followUp in
                await self?.received(followUp, for: wallId)
            }
            let id = UUID()
            isLive[wallId] = true
            let task = Task { [weak self] in
                await follower.run(from: cursor)
                self?.ended(id, for: wallId)
            }
            followers[wallId] = Follower(id: id, task: task, users: 1)
        }
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(3600))
        }
        release(wallId)
    }

    /// A follower stopped (refused): it is dropped, so the next page that follows the wall starts a new one. An old
    /// follower whose entry was replaced changes nothing.
    private func ended(_ id: UUID, for wallId: UUID) {
        guard followers[wallId]?.id == id else {
            return
        }
        followers[wallId] = nil
        isLive[wallId] = false
    }

    private func release(_ wallId: UUID) {
        guard let entry = followers[wallId] else {
            return
        }
        if entry.users > 1 {
            followers[wallId]?.users = entry.users - 1
        } else {
            entry.task.cancel()
            followers[wallId] = nil
            isLive[wallId] = false
        }
    }

    func received(_ followUp: FeedFollowUp, for wallId: UUID) {
        guard !followUp.isEmpty else {
            return
        }
        pending[wallId]?.cancel()
        pending[wallId] = Task { [weak self, debounce] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else {
                return
            }
            self?.bump(wallId)
        }
    }

    func bump(_ wallId: UUID) {
        revisions[wallId, default: 0] += 1
    }

    func bumpList() {
        listRevision += 1
    }

    /// Everything: a resync of the reader's own rows.
    func bumpAll() {
        resyncs += 1
        listRevision += 1
    }
}
