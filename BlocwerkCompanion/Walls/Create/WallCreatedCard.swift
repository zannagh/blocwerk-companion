import SwiftUI

/// The wall exists but its photo did not arrive: say so, and go on to the wall or its settings, never back to the form.
struct WallCreatedCard: View {
    let wallId: UUID
    let problem: String

    @Environment(\.showWallRoutes) private var showWallRoutes

    var body: some View {
        BWCard(title: "Wall created") {
            BWNotice(text: problem, kind: .warning)
            HStack(spacing: BWSpace.l) {
                Button("Open the wall") { showWallRoutes([.wall(wallId)]) }
                    .buttonStyle(BWPrimaryButtonStyle(compact: true))
                Button("Wall Settings") { showWallRoutes([.wall(wallId), .wallSettings(wallId)]) }
                    .buttonStyle(BWSecondaryButtonStyle(compact: true))
            }
        }
    }
}
