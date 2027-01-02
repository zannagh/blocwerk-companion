import Foundation

/// A shared hold product of the `holds` document: a manufacturer's model. An unapproved one comes by its name only
/// (no buy link, no picture).
struct HoldsDocumentProduct: Codable, Hashable, Sendable, Identifiable {
    let id: UUID
    let manufacturer: String
    let name: String
    let buyUrl: String?
    /// Changes when the picture does; nil without one.
    let imageSha: String?
    /// How it can be mounted, `Screw` and `Bolt`; nil when nobody said, and from an instance older than 1.25.0, as are
    /// the three below.
    var mounts: [String]? = nil
    /// The holds of the set it is sold as, in order; nil for a single hold.
    var set: [HoldProductSetHold]? = nil
    var prices: [HoldProductPrice]? = nil
    /// The picture this wall shows, which is its own where it differs from `imageSha`.
    var wallImageSha: String? = nil
    /// The 3D shapes this wall shows of it; nil without one, and from an instance older than 1.27.0.
    var models: [HoldProductModel]? = nil

    /// The hash of the picture to show.
    var shownImageSha: String? {
        wallImageSha ?? imageSha
    }
}
