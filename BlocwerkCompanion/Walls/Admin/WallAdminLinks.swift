import SwiftUI

/// The wall carousel's first page, after the activity: the admin pages for an admin, the danger zone for everyone.
struct WallAdminLinks: View {
    let wallId: UUID

    @Environment(\.wallAdmin) private var service
    @Environment(\.wallDataSource) private var source
    @State private var model: WallAdminModel
    /// The reader may edit the wall's holds (owner, admin, moderator), as the instance says.
    @State private var mayEditHolds = false

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: WallAdminModel(wallId: wallId))
    }

    var body: some View {
        BWCard(title: "Settings") {
            if model.isAdmin {
                link("Wall Settings", symbol: "slider.horizontal.3", route: .wallSettings(wallId))
                link("Panel photos", symbol: "rectangle.on.rectangle.angled", route: .panelPhotos(wallId))
                link("3D scans", symbol: "camera.metering.matrix", route: .wallScan(wallId))
            }
            if mayEditHolds {
                link("Edit holds", symbol: "hand.point.up.left", route: .holdEditor(wallId))
                // Always reachable for editors: the overview's reminder hides once the links are finalized.
                link(PanelLinkText.title, symbol: "link", route: .panelLinks(wallId))
            }
            if !model.isAdmin, hasPanelPhotos {
                // Offline the role is not known; what was prepared here can still be continued.
                link("Panel photos", symbol: "rectangle.on.rectangle.angled", route: .panelPhotos(wallId))
            }
            link("Danger zone", symbol: "exclamationmark.triangle", route: .wallDangerZone(wallId))
            if let failure = model.failure {
                Text(failure).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
        .task { await model.loadSettings(service) }
        .task(id: source?.cacheIdentity) { mayEditHolds = await source?.facts(wallId).mayEditHolds ?? false }
    }

    private var hasPanelPhotos: Bool {
        source.map { PanelPhotoStore(partition: $0.cacheIdentity, wallId: wallId).load() != nil } ?? false
    }

    private func link(_ title: String, symbol: String, route: WallRoute) -> some View {
        NavigationLink(value: route) {
            HStack {
                Label(title, systemImage: symbol).bwFont(.button).foregroundStyle(.bwTextHeading)
                Spacer()
                Image(systemName: "chevron.right").foregroundStyle(.bwTextSecondary)
            }
            .frame(minHeight: 44)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }
}
