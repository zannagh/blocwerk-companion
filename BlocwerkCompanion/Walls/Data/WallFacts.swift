import Foundation

/// What the wall page shows beyond the documents: its member count, and for an editor the cross-panel link state.
/// Each is nil where the instance does not tell the app (yet).
struct WallFacts: Hashable, Sendable {
    var memberCount: Int?
    /// Set only for a reader who may edit holds; nil hides the admin hint.
    var links: WallLinkStatus?

    static let unknown = WallFacts()
}
