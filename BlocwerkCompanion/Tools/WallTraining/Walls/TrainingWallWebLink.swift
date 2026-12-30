import SwiftUI

/// To the wall's settings on the website, where the app cannot show everything an owner has to know before agreeing.
struct TrainingWallWebLink: View {
    let wallId: UUID

    var body: some View {
        WebLinkRow(
            title: "Open the wall's settings on the website", hint: "Switching on is explained there",
            path: "/walls/\(WallPaths.id(wallId))?view=settings")
    }
}
