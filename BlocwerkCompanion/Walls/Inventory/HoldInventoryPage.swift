import SwiftUI

/// A wall's hold inventory, as the web's page: its live holds grouped by the shared product they are, most holds
/// first, from the documents the wall page already reads. Read-only; products are set on the web.
struct HoldInventoryPage: View {
    @Environment(\.wallDataSource) private var source
    @State private var model: HoldInventoryModel

    init(wallId: UUID) {
        _model = State(initialValue: HoldInventoryModel(wallId: wallId))
    }

    var body: some View {
        VStack(spacing: 0) {
            switch model.state {
            case .loading:
                BWLoadingText()
                Spacer()
            case .failed(let message):
                BWPage {
                    BWEmptyState(title: "The inventory is not available", message: message)
                }
            case .loaded(let inventory):
                BWPage {
                    BWPageTitle("Hold inventory")
                    list(inventory)
                }
            }
        }
        .background(.bwBg)
        .bwTopBar(model.wallName)
        .task(id: source?.cacheIdentity) { await model.load(from: source) }
    }

    @ViewBuilder
    private func list(_ inventory: HoldInventory) -> some View {
        Text(HoldInventoryText.totals(inventory))
            .bwFont(.secondary)
            .foregroundStyle(.bwTextSecondary)
        if inventory.productCount > 0 {
            HoldInventoryControls(model: model, manufacturers: inventory.manufacturers)
            BWCard {
                // Lazy: a row, and so its picture's read, starts when it scrolls into view, not all at once.
                LazyVStack(alignment: .leading, spacing: BWSpace.xl) {
                    ForEach(model.shown) { group in
                        HoldInventoryRow(group: group)
                    }
                }
            }
        }
    }
}
