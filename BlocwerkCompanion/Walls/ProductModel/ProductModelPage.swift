import SwiftUI

/// A product's 3D shape, to turn and come closer to; by finger, or by the buttons under it.
struct ProductModelPage: View {
    let shape: ProductModelRef

    @State private var model: ProductModelPageModel
    /// Counts the tries: *Try again* starts the load anew, and leaving the page calls it off.
    @State private var attempt = 0
    @Environment(\.dismiss) private var dismiss

    init(shape: ProductModelRef, loader: ProductModelLoader) {
        self.shape = shape
        _model = State(initialValue: ProductModelPageModel { try await loader.data(for: shape) })
    }

    var body: some View {
        VStack(spacing: BWSpace.l) {
            header
            stage
                .frame(maxWidth: .infinity, minHeight: 200, maxHeight: .infinity)
                .background(.bwBgSurfaceAlt, in: .rect(cornerRadius: BWRadius.md))
                .clipShape(.rect(cornerRadius: BWRadius.md))
            // Scrolls only where the words are too large to fit under the shape.
            ViewThatFits(in: .vertical) {
                ProductModelPageControls(model: model)
                ScrollView { ProductModelPageControls(model: model) }
            }
        }
        .padding(BWSpace.xl)
        .background(.bwBg)
        .task(id: attempt) { await model.load() }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: BWSpace.m) {
            Text("3D shape: \(shape.title)")
                .bwFont(.body)
                .foregroundStyle(.bwTextHeading)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.bwTextHeading)
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel("Close")
        }
    }

    @ViewBuilder
    private var stage: some View {
        if case .shown(let mesh) = model.state {
            ProductModelStage(mesh: mesh, orbit: $model.orbit)
                .accessibilityElement()
                .accessibilityLabel("3D shape of \(shape.title)")
                .accessibilityAddTraits(.isImage)
                .accessibilityAction(named: "Closer") { model.orbit.zoom(by: 1.25) }
                .accessibilityAction(named: "Farther") { model.orbit.zoom(by: 0.8) }
                .accessibilityAction(named: "See more from above") { tip(-1) }
                .accessibilityAction(named: "See more from below") { tip(1) }
        } else {
            ProductModelWaiting(model: model) { attempt += 1 }
        }
    }

    private func tip(_ step: Float) {
        model.orbit.turn(across: 0, down: step * ProductModelPageModel.step)
    }
}
