import Foundation

/// A manufacturer's model, shared by all walls of the instance.
struct HoldProduct: Decodable, Equatable, Identifiable, Sendable {
    let id: UUID
    let manufacturerId: UUID
    let manufacturer: String
    let name: String
    let buyUrl: String?
    /// Changes when the picture does; nil without one.
    let imageSha: String?
    let approval: HoldProductApproval
    var mounts: [String]? = nil
    var set: [HoldProductSetHold]? = nil
    var prices: [HoldProductPrice]? = nil
    var wallImageSha: String? = nil
    /// True when the wall asked for shows its own version of some of it.
    var changedForWall: Bool? = nil
    /// The 3D shapes the wall asked for shows (app API 1.27.0).
    var models: [HoldProductModel]? = nil

    /// What the picture's view and cache read.
    var pictured: HoldsDocumentProduct {
        HoldsDocumentProduct(
            id: id, manufacturer: manufacturer, name: name, buyUrl: buyUrl, imageSha: imageSha, mounts: mounts, set: set,
            prices: prices, wallImageSha: wallImageSha)
    }
}
