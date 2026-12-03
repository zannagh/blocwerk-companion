import SwiftUI

/// The "Panel photos" page of a wall, over the one model its photos have.
struct PanelPhotosPage: View {
    let wallId: UUID

    @Environment(\.wallDataSource) private var source

    var body: some View {
        if let source {
            PanelPhotosContent(model: PanelPhotosModels.model(partition: source.cacheIdentity, wallId: wallId))
        }
    }
}
