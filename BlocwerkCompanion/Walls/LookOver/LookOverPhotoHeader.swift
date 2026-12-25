import SwiftUI

/// Above the photo: the hold as it was, whose boulders use it, and what is asked.
struct LookOverPhotoHeader: View {
    let finding: LookOverFinding
    let wallId: UUID
    let client: APIClient?

    var body: some View {
        AdaptiveRow {
            if finding.details.hasOld {
                ReviewCropImage(
                    path: APIClient.lookOverPicturePath(wallId, findingId: finding.id, view: .old), client: client,
                    caption: "Before the update", isThumbnail: true, thumbnailSide: 84)
                    .id(finding.id)
            }
            VStack(alignment: .leading, spacing: BWSpace.xxs) {
                Text(LookOverCardCopy.holdLabel(finding)).bwFont(.sectionTitle).foregroundStyle(.bwTextHeading)
                    .accessibilityAddTraits(.isHeader)
                Text(LookOverCardCopy.boulderLine(finding)).bwFont(.small).foregroundStyle(.bwTextSecondary)
                Text(LookOverCardCopy.pointQuestion(finding)).bwFont(.small).foregroundStyle(.bwText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, BWSpace.xl)
        .padding(.vertical, BWSpace.m)
    }
}
