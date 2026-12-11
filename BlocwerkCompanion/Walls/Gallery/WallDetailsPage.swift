import SwiftUI

/// The wall carousel's details page: the gallery and the temperature.
struct WallDetailsPage: View {
    let wallId: UUID
    var isAdmin = false

    @Environment(\.wallIsReadOnly) private var isReadOnly

    var body: some View {
        BWPage {
            BWPageTitle(WallPage.details.title)
            GalleryCard(wallId: wallId, isAdmin: isAdmin)
            // The temperature is read for the wall's climbers only.
            if !isReadOnly {
                WallTemperatureCard(wallId: wallId)
            }
        }
        .defaultScrollAnchor(DebugLaunch.scrollsToBottom ? .bottom : nil)
    }
}
