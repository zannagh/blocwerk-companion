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

    /// What the picture's view and cache read.
    var pictured: HoldsDocumentProduct {
        HoldsDocumentProduct(id: id, manufacturer: manufacturer, name: name, buyUrl: buyUrl, imageSha: imageSha)
    }
}
