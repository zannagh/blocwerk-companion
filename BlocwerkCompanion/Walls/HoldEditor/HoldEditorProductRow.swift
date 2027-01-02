import SwiftUI

/// The picked hold's product on its card: what it is, and how to set or clear it.
struct HoldEditorProductRow: View {
    let hold: EditedHold
    let session: HoldEditorSession

    @Environment(\.holdProductSource) private var source
    @State private var read: HoldProductRead?
    @State private var isPicking = false

    /// The product read, when it is the one the hold has now.
    private var product: HoldProduct? {
        read?.id == hold.productId ? read?.product : nil
    }

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.s) {
            Divider()
            summary
            facts
            shape
            ViewThatFits(in: .horizontal) {
                HStack(spacing: BWSpace.m) { buttons(BWSecondaryButtonStyle(compact: true)) }
                VStack(spacing: BWSpace.m) { buttons(BWSecondaryButtonStyle(fullWidth: true)) }
            }
            place
            Divider()
        }
        .padding(.vertical, BWSpace.m)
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

    /// Only an instance that knows of sets and mountings says whether a wall changed a product.
    @ViewBuilder
    private var facts: some View {
        if let product, product.changedForWall != nil {
            HoldEditorProductFacts(product: product)
        }
    }

    /// The 3D shape of the hold picked, as the wall's version of the product has it.
    @ViewBuilder
    private var shape: some View {
        if let product, read?.isOfWall == true, let wallId = source?.wallId {
            ProductModelButtons(shapes: ProductModelRef.of(product, wallId: wallId, setMember: hold.setMemberId))
        }
    }

    @ViewBuilder
    private var place: some View {
        switch read?.id == hold.productId ? read?.placement ?? .none : .none {
        case .none:
            EmptyView()
        case .waiting:
            BWLoadingText()
        case .failed:
            BWNotice(text: "Could not read this wall's version of the product.", kind: .danger)
            Button("Try again") { readWall() }
                .buttonStyle(BWSecondaryButtonStyle(compact: true))
        case .ready(let own):
            HoldPlaceRows(hold: hold, product: own, model: session.model)
            HoldProductWebsiteLink(wallId: source?.wallId)
        }
    }

    /// Reads the wall's version of the product just picked; the picker lists the shared catalogue.
    private func readWall() {
        guard let source, let picked = read else {
            return
        }
        Task {
            let own = await picked.readingWall(from: source)
            if read?.id == own.id {
                read = own
            }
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
            read = .picked(product)
            model.change(id) { $0.productId = product.id }
            readWall()
        }
    }
}
