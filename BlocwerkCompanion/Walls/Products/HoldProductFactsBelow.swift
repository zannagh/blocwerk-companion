import SwiftUI

/// An inventory row's words with the product's facts under them.
struct HoldProductFactsBelow: ViewModifier {
    let group: HoldInventoryGroup
    let wallId: UUID

    func body(content: Content) -> some View {
        VStack(alignment: .leading, spacing: BWSpace.xxs) {
            content
            HoldProductFacts(
                product: group.product,
                setLine: HoldProductText.onWall(group.product.set, holds: group.setHolds, unnumbered: group.unnumbered))
            HoldProductOwnVersionLine(productId: group.id, wallId: wallId)
            ProductModelButtons(shapes: ProductModelRef.all(of: group.product, wallId: wallId))
        }
    }
}
