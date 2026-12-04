import SwiftUI

/// A panel's old photo, or why there is none.
struct PanelReferenceImage: View {
    let wallId: UUID
    let place: PanelPlace

    var body: some View {
        // The photo fills a box of its own, so its size never changes the layout.
        Color.bwBgSurfaceAlt
            .overlay { content }
            .clipped()
            .clipShape(.rect(cornerRadius: BWRadius.small))
            .accessibilityHidden(true)
    }

    @ViewBuilder
    private var content: some View {
        if let sha = place.sha {
            WallPhoto(wallId: wallId, sha: sha, widths: [640, 1280]) { image in
                Image(uiImage: image).resizable().scaledToFill()
            }
        } else {
            VStack(spacing: BWSpace.xs) {
                Image(systemName: place.isLive ? "photo" : "plus.viewfinder")
                Text(place.isLive ? "No earlier photo" : "New panel")
            }
            .bwFont(.caption)
            .foregroundStyle(.bwTextSecondary)
        }
    }
}
