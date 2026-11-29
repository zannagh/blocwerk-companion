import SwiftUI

/// The wall carousel's details page: the gallery and the temperature.
struct WallDetailsPage: View {
    let wallId: UUID
    var isAdmin = false

    var body: some View {
        BWPage {
            BWPageTitle(WallPage.details.title)
            GalleryCard(wallId: wallId, isAdmin: isAdmin)
            WallTemperatureCard(wallId: wallId)
        }
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
    }
}
