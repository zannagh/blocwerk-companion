import SwiftUI

/// A clip in the strip: its poster frame (or a quiet placeholder), a play button or the "optimizing" badge, and the
/// uploader's name.
struct BetaVideoTile: View {
    let wallId: UUID
    let video: BetaVideo
    var service: (any BetaVideoService)?

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.xs) {
            ZStack {
                poster
                badge
            }
            .frame(width: 112, height: 150)
            .clipShape(.rect(cornerRadius: BWRadius.small))
            Text(video.uploaderName)
                .bwFont(.caption)
                .foregroundStyle(.bwTextSecondary)
                .lineLimit(1)
                .frame(width: 112, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(video.isPlayable ? video.title : "\(video.title), still optimizing")
        .accessibilityAddTraits(.isButton)
    }

    /// The poster frame; a clip without one gets a quiet tile, as the web does.
    @ViewBuilder
    private var poster: some View {
        if WallPaths.isSha(video.thumbnailSha) {
            WallPhoto(wallId: wallId, sha: video.thumbnailSha, widths: WallPhotoWidths.card) { photo in
                Image(uiImage: photo).resizable().scaledToFill()
            }
        } else {
            SignedPoster(video: video, service: service)
        }
    }

    @ViewBuilder
    private var badge: some View {
        if video.isPlayable {
            Image(systemName: "play.fill")
                .font(.system(size: 18))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(.black.opacity(0.55), in: .circle)
        } else {
            Text("…")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(.black.opacity(0.55), in: .circle)
        }
    }
}
