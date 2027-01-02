import SwiftUI

/// A product's 3D shapes as buttons: one for a single hold, one per hold of a set. Draws nothing without a shape, or
/// for a reader who is not signed in.
struct ProductModelButtons: View {
    let shapes: [ProductModelRef]

    @Environment(\.wallDataSource) private var source
    @State private var shown: ProductModelRef?

    var body: some View {
        if !shapes.isEmpty, let loader = source?.productModels {
            FlowRow(spacing: BWSpace.m) {
                ForEach(shapes) { shape in
                    Button(shape.button) { shown = shape }
                        .buttonStyle(BWSecondaryButtonStyle(compact: true))
                        .accessibilityLabel("3D shape of \(shape.title)")
                }
            }
            .padding(.top, BWSpace.xs)
            .fullScreenCover(item: $shown) { shape in
                ProductModelPage(shape: shape, loader: loader)
            }
        }
    }
}
