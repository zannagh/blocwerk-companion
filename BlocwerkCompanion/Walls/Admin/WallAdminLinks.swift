import SwiftUI

/// The wall carousel's first page, after the activity: the admin pages for an admin, the danger zone for everyone.
struct WallAdminLinks: View {
    let wallId: UUID

    @Environment(\.wallAdmin) private var service
    @State private var model: WallAdminModel

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: WallAdminModel(wallId: wallId))
    }

    var body: some View {
        BWCard(title: "Settings") {
            if model.isAdmin {
                link("Wall Settings", symbol: "slider.horizontal.3", route: .wallSettings(wallId))
                link("iPhone scan", symbol: "camera.metering.matrix", route: .wallScan(wallId))
            }
            link("Danger zone", symbol: "exclamationmark.triangle", route: .wallDangerZone(wallId))
            if let failure = model.failure {
                Text(failure).bwFont(.small).foregroundStyle(.bwTextSecondary)
            }
        }
        .task { await model.loadSettings(service) }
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
