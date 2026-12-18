import SwiftUI

/// The original photo with the boulder's original holds, laid over the hold picker while "Hold to see original" is
/// held. It takes no touches.
struct ReviseOriginalPeek: View {
    let wallId: UUID
    let original: BoulderOriginal
    /// The panel the picker shows; the old photo of the same cell is shown when it carries the boulder's holds.
    let beside: WallPanel?

    var body: some View {
        if let panel = original.panel(beside: beside) {
            ZStack(alignment: .topLeading) {
                Color.bwBg
                WallPhoto(wallId: wallId, sha: panel.sha, widths: WallPhotoWidths.panel) { image in
                    Image(uiImage: image)
                        .resizable()
                        .overlay {
                            HoldOverlay(
                                holds: original.grid.boulderHolds(on: panel, holdIds: Set(original.roles.keys)),
                                roles: original.roles)
                        }
                        .aspectRatio(image.size.width / max(image.size.height, 1), contentMode: .fit)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                Text("Original")
                    .bwFont(.caption)
                    .foregroundStyle(.white)
                    .padding(.horizontal, BWSpace.m)
                    .padding(.vertical, BWSpace.xs)
                    .background(.black.opacity(0.55), in: .capsule)
                    .padding(BWSpace.m)
            }
            .clipShape(.rect(cornerRadius: BWRadius.card))
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("The wall as it was when this boulder was set, with its original holds")
        }
    }
}
