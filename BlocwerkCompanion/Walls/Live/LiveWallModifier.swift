import SwiftUI

/// Keeps a wall page current: it loads when the instance or the wall's live revision changes, follows the wall's
/// feed while the app is in the foreground and the wall is loaded, and reloads on pull to refresh.
struct LiveWallModifier: ViewModifier {
    let wallId: UUID
    let isLoaded: Bool
    let cursor: String?
    let reload: @MainActor () async -> Void

    @Environment(\.wallDataSource) private var source
    @Environment(WallLiveCenter.self) private var live
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        let follow = FollowKey(identity: source?.cacheIdentity, isActive: phase == .active, isLoaded: isLoaded)
        content
            .task(id: ReloadKey(identity: source?.cacheIdentity, revision: live.revision(of: wallId))) {
                await reload()
            }
            .task(id: follow) {
                guard follow.shouldFollow, let feed = source as? any WallFeedSource else {
                    return
                }
                await live.follow(wallId, feed: feed, from: cursor)
            }
            .refreshable { await reload() }
    }
}

extension View {
    func liveWall(
        _ wallId: UUID, isLoaded: Bool, cursor: String?, reload: @escaping @MainActor () async -> Void
    ) -> some View {
        modifier(LiveWallModifier(wallId: wallId, isLoaded: isLoaded, cursor: cursor, reload: reload))
    }
}
