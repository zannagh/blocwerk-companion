import SwiftUI

/// The small pictures of a line: the hold before the update and now.
struct LookOverThumbnails: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?

    var body: some View {
        HStack(spacing: BWSpace.s) {
            ForEach(LookOverDeck.pictures(finding).filter { $0.view != .model }) { picture in
                ReviewCropImage(
                    path: APIClient.lookOverPicturePath(wallId, findingId: finding.id, view: picture.view), client: client,
                    caption: picture.caption, isThumbnail: true)
            }
        }
    }
}
