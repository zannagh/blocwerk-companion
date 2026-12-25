import SwiftUI

/// The pencil on the overview's photo, as on the web's wall page: opens the hold editor on this photo.
struct PanelEditLink: View {
    let wallId: UUID
    let panelId: UUID
    /// Beside the right chevron, where the photo is too flat for both.
    var inset: CGFloat = 0

    var body: some View {
        NavigationLink(value: WallRoute.holdEditor(wallId, panelId: panelId)) {
            Label("Edit holds", systemImage: "pencil")
                .labelStyle(.iconOnly)
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(.bwTextHeading)
                .frame(width: 44, height: 44)
                .background(.bwBgSurface, in: .circle)
                .overlay { Circle().strokeBorder(.bwBorder) }
                .bwShadow(.md)
        }
        .buttonStyle(.plain)
        .padding(BWSpace.m)
        .padding(.trailing, inset)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
    }
}
