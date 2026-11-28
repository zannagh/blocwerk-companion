import Foundation

/// The reader's own rows across walls (`/api/v1/me/changes`), polled when the app comes to the foreground: no stream
/// carries them. A mark on a wall reloads that wall, `walls.changed` the wall list, a resync everything. The cursor is
/// kept per instance, so a change made on the web while the app was closed still arrives.
@MainActor
struct MineChangesPoll {
    let feed: any WallFeedSource
    let defaults: UserDefaults
    let key: String

    init(feed: any WallFeedSource, partition: String, defaults: UserDefaults = .standard) {
        self.feed = feed
        self.defaults = defaults
        key = "meChangesCursor-\(partition)"
    }

    func poll(into center: WallLiveCenter) async {
        var cursor = defaults.string(forKey: key)
        let first = cursor == nil
        for _ in 0..<8 {
            guard let page = try? await feed.myChanges(after: cursor), !Task.isCancelled else {
                return
            }
            cursor = page.next
            defaults.set(page.next, forKey: key)
            // The first poll only learns where the feed is: the pages on screen were just read.
            if !first {
                Self.apply(page, to: center)
            }
            if !page.more {
                return
            }
        }
    }

    static func apply(_ page: FeedChanges, to center: WallLiveCenter) {
        if page.resync {
            center.bumpAll()
            return
        }
        for event in page.events {
            switch event.kind {
            case "walls.changed", "access.revoked":
                center.bumpList()
            case "ticks.resync", "user.resync":
                center.bumpAll()
            default:
                if let wallId = event.wallId, !FeedFollowUp.of(kind: event.kind).isEmpty {
                    center.received(FeedFollowUp.of(kind: event.kind), for: wallId)
                }
            }
        }
    }
}
