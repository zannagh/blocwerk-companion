import SwiftUI

/// One hold of a suggestion: its panel photo cropped around it, with a ring in the hold's colour, as the web's thumbnail.
struct HoldLinkSuggestionThumb: View {
    let wallId: UUID
    let side: HoldLinkSuggestion.Side
    let sha: String?

    /// The crop spans this many hold radii, as on the web.
    private static let radiiPerThumb = 6.0
    private static let size: CGFloat = 56

    var body: some View {
        WallPhoto(wallId: wallId, sha: sha) { photo in
            let span = min(max(side.radius * Self.radiiPerThumb, 0.03), 1)
            let width = Self.size / span
            let height = width * photo.size.height / max(photo.size.width, 1)
            Image(uiImage: photo)
                .resizable()
                .frame(width: width, height: height)
                .offset(x: Self.size / 2 - side.x * width + (width - Self.size) / 2,
                        y: Self.size / 2 - side.y * height + (height - Self.size) / 2)
                .frame(width: Self.size, height: Self.size)
                .clipped()
        }
        .frame(width: Self.size, height: Self.size)
        .clipShape(.rect(cornerRadius: BWRadius.sm))
        .overlay {
            Circle()
                .strokeBorder(HoldPalette.rgb(HoldPalette.color(side.color).strokeHex), lineWidth: 2)
                .padding(Self.size * 0.3)
        }
        .accessibilityLabel("The hold on the \(side.panelName.lowercased())")
    }
}
