import SwiftUI

/// A hold product's picture from the cache, or a quiet square while it loads or without one.
struct HoldProductPicture: View {
    let product: HoldsDocumentProduct
    /// The wall whose own picture it may be.
    var wallId: UUID? = nil

    @Environment(\.wallDataSource) private var source
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                Image(systemName: "circle.hexagongrid").font(.system(size: 22)).foregroundStyle(.bwTextSecondary)
            }
        }
        .frame(width: 48, height: 48)
        .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: 6))
        .clipShape(.rect(cornerRadius: 6))
        .accessibilityHidden(true)
        .task(id: HoldProductImages.key(product)) {
            guard let source else {
                return
            }
            image = await HoldProductImages.shared.image(product, wallId: wallId, source: source)
        }
    }
}
