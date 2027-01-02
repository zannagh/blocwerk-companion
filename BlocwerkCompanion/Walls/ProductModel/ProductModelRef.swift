import Foundation

/// One 3D shape a wall shows, as a button and its page name it. The address is built from these ids and the hash: the
/// one the documents name is not read.
struct ProductModelRef: Identifiable, Hashable, Sendable {
    let wallId: UUID
    let productId: UUID
    /// The hold of the product's set it is; nil for a single hold.
    let setMember: UUID?
    let sha256: String
    let name: String
    /// That hold's name in the set.
    let member: String?

    var id: String {
        "\(productId)/\(setMember?.uuidString ?? "")/\(sha256)"
    }

    var title: String {
        member.map { "\(name), \($0)" } ?? name
    }

    var button: String {
        member.map { "3D \($0)" } ?? "3D"
    }

    /// The product's shapes on the wall, in the set's order; none from an instance that names none.
    static func all(of product: HoldsDocumentProduct, wallId: UUID) -> [ProductModelRef] {
        let set = product.set ?? []
        let order = Dictionary(set.enumerated().map { ($0.element.id, $0.offset) }) { first, _ in first }
        return (product.models ?? [])
            .filter { WallPaths.isSha($0.sha256) }
            .sorted { ($0.setMember.flatMap { order[$0] } ?? 0) < ($1.setMember.flatMap { order[$0] } ?? 0) }
            .map { model in
                ProductModelRef(
                    wallId: wallId, productId: product.id, setMember: model.setMember, sha256: model.sha256,
                    name: product.name, member: set.first { $0.id == model.setMember }?.name)
            }
    }

    /// The same for a product as the editor reads it.
    static func of(_ product: HoldProduct, wallId: UUID, setMember: UUID?) -> [ProductModelRef] {
        var pictured = product.pictured
        pictured.models = product.models
        return of(pictured, wallId: wallId, setMember: setMember)
    }

    /// The shapes of one hold of the product, as the editor shows it for the hold picked.
    static func of(_ product: HoldsDocumentProduct, wallId: UUID, setMember: UUID?) -> [ProductModelRef] {
        all(of: product, wallId: wallId).filter { $0.setMember == setMember }
    }
}
