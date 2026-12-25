import SwiftUI

/// The overview's last row: a member leaves the wall, its owner deletes it. It shows once it is known which of the two.
struct WallEndLink: View {
    let wallId: UUID

    @Environment(\.wallAdmin) private var service
    @Environment(AuthStore.self) private var auth
    @State private var model: WallAdminModel

    init(wallId: UUID) {
        self.wallId = wallId
        _model = State(initialValue: WallAdminModel(wallId: wallId))
    }

    var body: some View {
        VStack(spacing: 0) {
            if let title = WallEndText.title(model.settings, readerId: auth.readerId, hasFailed: model.failure != nil) {
                WallPageLink(
                    title: title, symbol: title == WallEndText.delete ? "trash" : "rectangle.portrait.and.arrow.right",
                    route: .wallDangerZone(wallId))
                    .bwCard(padding: BWSpace.xl)
            } else {
                // Something to attach the task to.
                Color.clear.frame(height: 0)
            }
        }
        .task { await model.loadSettings(service) }
    }
}
