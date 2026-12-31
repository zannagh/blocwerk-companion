import SwiftUI

/// The picked hold's product on its card: what it is, and how to set or clear it.
struct HoldEditorProductRow: View {
    let hold: EditedHold
    let session: HoldEditorSession

    @Environment(\.holdProductSource) private var source
    @Environment(InstanceStore.self) private var instances
    @State private var read: HoldProductRead?
    @State private var isPicking = false

    /// The product read, when it is the one the hold has now.
    private var product: HoldProduct? {
        read?.id == hold.productId ? read?.product : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            summary
            facts
            // Only an instance that knows of sets and mountings says whether a wall changed a product.
            if let product, product.changedForWall != nil {
                HoldPlaceRows(hold: hold, product: product, model: session.model)
                website
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { buttons(BWSecondaryButtonStyle(compact: true)) }
                VStack(spacing: BWSpace.m) { buttons(BWSecondaryButtonStyle(fullWidth: true)) }
            }
        }
        .task(id: hold.productId) {
            guard let id = hold.productId, product == nil else {
                return
            }
            read = await HoldProductRead.of(id, from: source) ?? read
        }
        .sheet(isPresented: $isPicking) {
            if let source {
                HoldProductPickerSheet(model: picker(source), present: product?.id ?? hold.productId)
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Text("Product").bwFont(.secondary).foregroundStyle(.bwText)
            HStack(spacing: BWSpace.m) {
                if let product, product.pictured.shownImageSha != nil {
                    HoldProductPicture(product: product.pictured, wallId: source?.wallId)
                }
                Text(HoldEditorText.product(hold.productId, read: read))
                    .bwFont(.secondary).foregroundStyle(.bwTextSecondary)
            }
            if let note = product.flatMap({ HoldEditorText.note($0.approval) }) {
                Text(note).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var facts: some View {
        if let product {
            HoldProductFacts(product: product.pictured, setLine: HoldProductText.set(product.set, holds: []))
            if product.changedForWall == true {
                Text(HoldProductText.ownVersion).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
            if let url = HoldProductRow(product: product.pictured, count: 1).buyURL {
                Link("Buy", destination: url).bwFont(.button).accessibilityLabel("Buy \(product.name)")
            }
        }
    }

    /// The product itself is changed on the website only, on the wall's inventory.
    @ViewBuilder
    private var website: some View {
        if let wallId = source?.wallId, let url = instances.pageURL(WallRoute.holdInventory(wallId).webPath) {
            Link("Change it on the website", destination: url)
                .bwFont(.secondary)
                .frame(minHeight: 44)
                .accessibilityHint("Opens the browser")
        }
    }

    @ViewBuilder
    private func buttons(_ style: BWSecondaryButtonStyle) -> some View {
        let word = hold.productId == nil ? "Set" : "Change"
        Button(word) { isPicking = true }
            .buttonStyle(style)
            .accessibilityLabel("\(word) product")
        if hold.productId != nil {
            Button("Clear") { session.model.change(hold.id) { $0.productId = nil } }
                .buttonStyle(style)
                .accessibilityLabel("Clear product")
        }
    }

    private func picker(_ source: HoldProductSource) -> HoldProductPickerModel {
        let (model, id) = (session.model, hold.id)
        return HoldProductPickerModel(source: source) { product in
            read = HoldProductRead(product)
            model.change(id) { $0.productId = product.id }
            // The picker lists the shared catalogue: the wall's version of it is read after.
            Task {
                if let own = try? await source.product(product.id), read?.id == own.id {
                    read = HoldProductRead(own)
                }
            }
        }
    }
}
