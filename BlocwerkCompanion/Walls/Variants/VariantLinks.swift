import Foundation

/// The links as the instance stored them (`PUT …/parent` and `PUT …/variants`), which may differ from what was sent.
struct VariantLinks: Codable, Equatable, Sendable {
    let boulderId: UUID
    let parentId: UUID?
    let variantIds: [UUID]
}
