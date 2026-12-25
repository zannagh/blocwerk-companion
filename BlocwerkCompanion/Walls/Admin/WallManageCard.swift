import SwiftUI

/// "Manage this wall" on the overview: the pages for running the wall. No card for a reader who runs nothing here.
struct WallManageCard: View {
    let wallId: UUID
    let isAdmin: Bool?
    let mayEditHolds: Bool

    @Environment(\.wallDataSource) private var source

    var body: some View {
        let rows = WallManageItem.rows(
            isAdmin: isAdmin, mayEditHolds: mayEditHolds, hasPreparedPhotos: isAdmin == nil && hasPreparedPhotos)
        if !rows.isEmpty {
            BWCard(title: "Manage this wall") {
                ForEach(rows) { row in
                    WallPageLink(title: row.title, symbol: row.symbol, route: row.route(wallId))
                }
            }
        }
    }

    private var hasPreparedPhotos: Bool {
        source.map { PanelPhotoStore(partition: $0.cacheIdentity, wallId: wallId).load() != nil } ?? false
    }
}
