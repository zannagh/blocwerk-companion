import SwiftUI

/// A wall's hold inventory, as the web's page: its live holds grouped by the shared product they are, most holds
/// first, then the holds without a product. It reads the documents the wall page already reads, so it works from
/// what this iPhone saved, and it is read-only: products are set in the hold editor or on the web. Update mode hides it
/// as it hides the wall.
struct HoldInventoryPage: View {
    @Environment(\.wallDataSource) private var source
    @Environment(\.wallAdmin) private var admin
    @Environment(AuthStore.self) private var auth
    /// The settings, read only for an older server whose wall document does not say update mode.
    @State private var settings: WallSettings?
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
                if let wall = model.wall, WallUpdateMode.hides(wall, readerId: auth.readerId, settings: settings) {
                    WallMaintenanceView(name: wall.name)
                } else {
                    BWPage {
                        if let savedAt = model.savedAt {
                            OfflineNotice(savedAt: savedAt)
                        }
                        BWPageTitle("Hold inventory")
                        list(inventory)
                    }
                }
            }
        }
        .background(.bwBg)
        .bwTopBar(model.wallName)
        .liveWall(model.wallId, isLoaded: model.isLoaded, cursor: model.cursor) {
            await model.load(from: source)
            let wallId = model.wallId
            settings = await WallUpdateMode.settings(for: model.wall, keeping: settings) { [admin] in
                try await admin?.settings(wallId)
            }
        }
    }

    @ViewBuilder
    private func list(_ inventory: HoldInventory) -> some View {
        if inventory.isEmpty {
            BWEmptyState(message: HoldInventoryText.empty)
        } else {
            Text(HoldInventoryText.totals(inventory))
                .bwFont(.secondary)
                .foregroundStyle(.bwTextSecondary)
            if inventory.productCount > 0 {
                HoldInventoryControls(model: model, manufacturers: inventory.manufacturers)
            }
            if !model.shown.isEmpty || model.shownUnassigned != nil {
                BWCard {
                    // Lazy: a row, and so its picture's read, starts when it scrolls into view, not all at once.
                    LazyVStack(alignment: .leading, spacing: BWSpace.xl) {
                        ForEach(model.shown) { group in
                            HoldInventoryRow(group: group, wallId: model.wallId)
                        }
                        if let unassigned = model.shownUnassigned {
                            HoldInventoryUnassignedRow(unassigned: unassigned)
                        }
                    }
                }
            }
        }
    }
}
