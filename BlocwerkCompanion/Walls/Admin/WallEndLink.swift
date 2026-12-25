import SwiftUI

/// The overview's last row: a member leaves the wall, its owner deletes it. The page behind it asks first.
struct WallEndLink: View {
    let wallId: UUID
    let isOwner: Bool

    var body: some View {
        WallPageLink(
            title: WallEndText.title(isOwner: isOwner), symbol: isOwner ? "trash" : "rectangle.portrait.and.arrow.right",
            route: .wallDangerZone(wallId))
            .bwCard(padding: BWSpace.xl)
    }
}
