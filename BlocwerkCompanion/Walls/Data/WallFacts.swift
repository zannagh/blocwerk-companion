import Foundation

/// What the wall page shows beyond the documents: its member count, and for an editor the cross-panel link state.
/// Each is nil where the instance does not tell the app (yet).
struct WallFacts: Hashable, Sendable {
    var memberCount: Int?
    /// Set only for a reader who may edit holds; nil hides the admin hint.
    var links: WallLinkStatus?
    /// The reader is an admin of the wall (may add and delete its gallery photos); nil when the instance does not say.
    var isAdmin: Bool?
    /// The reader is a read-only guest, who is shown no mark on a disputed grade; nil when not read.
    var isGuest: Bool?
    /// The reader may edit the wall's holds (admin or moderator); nil when the instance does not say.
    var mayEditHolds: Bool?
    /// Holds linked across panels, as pairs of ids: one physical hold each (the usage counts take them once). Nil when they
    /// could not be read, which is not the same as having none.
    var linkPairs: [[UUID]]?

    static let unknown = WallFacts()
}
