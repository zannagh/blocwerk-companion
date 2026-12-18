import Foundation
@testable import Blocwerk

/// The products, panels and documents of the web's `HoldInventoryTests`, so the app's port is held to the same cases.
enum HoldInventorySupport {
    static let jug = HoldsDocumentProduct(
        id: UUID(), manufacturer: "Euro Holds", name: "Jug", buyUrl: "https://example.com/jug", imageSha: "ab12")
    static let crimp = HoldsDocumentProduct(id: UUID(), manufacturer: "Euro Holds", name: "Crimp", buyUrl: nil, imageSha: nil)
    static let pinch = HoldsDocumentProduct(id: UUID(), manufacturer: "Kilter", name: "Pinch", buyUrl: nil, imageSha: nil)
    static let centre = WallDocumentPanel(id: UUID(), col: 0, row: 0, generation: 0, sha: nil, type: "image/jpeg")
    static let right = WallDocumentPanel(id: UUID(), col: 1, row: 0, generation: 0, sha: nil, type: "image/jpeg")

    static func hold(_ product: HoldsDocumentProduct?, on panel: WallDocumentPanel?, kept: Bool = false) -> HoldsDocumentHold {
        HoldsDocumentHold(
            id: UUID(), panelId: panel?.id, generation: 0, x: 0.5, y: 0.5, radius: 0.02, color: nil, category: "Hold",
            handType: nil, onKickboard: false, isVirtual: panel == nil, kept: kept, stackedOn: nil, shape: nil,
            control: nil, holes: nil, product: product?.id)
    }

    /// A holds document of these holds, listing each product once (nil when there is none), as the web's fixture does.
    static func document(_ holds: [(HoldsDocumentProduct?, WallDocumentPanel?)]) -> HoldsDocument {
        var products: [HoldsDocumentProduct] = []
        for case (let product?, _) in holds where !products.contains(product) {
            products.append(product)
        }
        return HoldsDocument(
            v: 1, wallId: UUID(), generation: 0, holds: holds.map { hold($0.0, on: $0.1) },
            products: products.isEmpty ? nil : products)
    }

    static func wall(_ panels: [WallDocumentPanel]) -> WallDocument {
        WallDocument(v: 1, wallId: UUID(), name: "Attic", description: nil, angle: 0, generation: 0, photoSha: nil, panels: panels)
    }
}
