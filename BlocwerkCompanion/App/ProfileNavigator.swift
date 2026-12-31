import Observation

/// Another tab's way to the Profile's public walls card.
@MainActor
@Observable
final class ProfileNavigator {
    static let publicSharingAnchor = "publicSharing"

    var showsPublicSharing = false
    /// "Needs your attention" is open.
    var showsAttention = DebugLaunch.opensAttention
}
