import SwiftUI

/// One wall in My Walls: its photo, name and boulder count, as the web app's wall card.
struct WallCard: View {
    let wall: WallSummary

    var body: some View {
        HStack(spacing: BWSpace.xl) {
            WallPhoto(wallId: wall.id, sha: wall.photoSha) { image in
                Image(uiImage: image).resizable().scaledToFill()
            }
            .frame(width: 80, height: 80)
            .clipShape(.rect(cornerRadius: BWRadius.small))
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: BWSpace.xs) {
                Text(wall.name)
                    .bwFont(.sectionTitle)
                    .foregroundStyle(.bwTextHeading)
                    .multilineTextAlignment(.leading)
                if let count = wall.boulderCountText {
                    Text(count)
                        .bwFont(.small)
                        .foregroundStyle(.bwTextSecondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(BWSpace.xl)
        .background(.bwBgSurface, in: .rect(cornerRadius: BWRadius.card))
        .bwShadow(.md)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }
}
