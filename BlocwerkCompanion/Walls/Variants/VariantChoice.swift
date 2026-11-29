import Foundation

/// A boulder the "Mark Variant" page can link, as the web's `BoulderVariantChoice`.
struct VariantChoice: Hashable, Identifiable, Sendable {
    let id: UUID
    let name: String
    let grade: String?
    /// Already a variant of this boulder.
    let isVariant: Bool
    /// This boulder's parent.
    let isParent: Bool
    /// A variant of the same parent.
    let isSibling: Bool
    /// The reader may edit it (`boulder-meta`'s `canEdit`; true when the instance did not say).
    let canMove: Bool
    /// Its own variants, which move with it.
    let variantCount: Int
    /// Its parent, when that is another boulder.
    let parentName: String?
}
