import SwiftUI

/// The wall carousel's details page: the gallery natively; the temperature and the rest stay on the web.
struct WallDetailsPage: View {
    let wallId: UUID
    var isAdmin = false

    var body: some View {
        BWPage {
            BWPageTitle(WallPage.details.title)
            GalleryCard(wallId: wallId, isAdmin: isAdmin)
            WebPageCard(
                path: "\(WallRoute.wall(wallId).webPath)?view=details",
                message: "The wall's temperature and uploads are on the web for now.")
        }
    }
}
