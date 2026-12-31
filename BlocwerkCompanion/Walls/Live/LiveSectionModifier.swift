import SwiftUI

/// Follows a gym section's feed while a page of it is open, so that its comments, grade discussions, counts and changes
/// appear without a refresh. The feed says only that something changed: the page, which reloads on the section's live
/// revision, reads it again through its own routes, where names and blocks are already applied.
struct LiveSectionModifier: ViewModifier {
    let sectionId: UUID

    @Environment(\.wallDataSource) private var source
    @Environment(WallLiveCenter.self) private var live
    @Environment(ContractNoticeModel.self) private var contract: ContractNoticeModel?
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        let follow = Self.key(identity: source?.cacheIdentity, isActive: phase == .active, served: contract?.served)
        content.task(id: follow) {
            guard follow.shouldFollow, let feed = source as? any WallFeedSource else {
                return
            }
            // No cursor: the first catch-up also brings whatever changed while the page was not followed.
            await live.follow(sectionId, feed: feed, from: nil)
        }
    }

    /// "Loaded" here is an instance that serves sections a feed: an older one would be asked again and again.
    static func key(identity: String?, isActive: Bool, served: ServedContract?) -> FollowKey {
        FollowKey(identity: identity, isActive: isActive, isLoaded: served?.feedsSections == true)
    }
}
