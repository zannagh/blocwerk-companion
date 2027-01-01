import Foundation

extension ScanLinkSource {
    /// One wall with the sample products, for the debug launch; every send works and nothing leaves the app.
    static var sample: ScanLinkSource {
        let shelf = HoldProductShelf.sample.source
        let wall = MeWall(
            id: UUID(uuidString: "5B000000-0000-4000-8000-000000000001") ?? UUID(), name: "The Attic", memberCount: 2,
            hasPhoto: false, photoSha: nil, role: "Admin")
        return ScanLinkSource(
            instance: "sample", host: "sample",
            walls: { [wall] },
            wallProducts: { _ in
                var read: [HoldsDocumentProduct] = []
                for maker in try await shelf.manufacturers() {
                    read += try await shelf.products(maker.id).map(\.pictured)
                }
                return read
            },
            search: { _ in shelf },
            wallProduct: { try await shelf.product($1) },
            send: { _, link in try await shelf.product(link.productId) },
            remove: { _ in true },
            pictures: nil)
    }
}
