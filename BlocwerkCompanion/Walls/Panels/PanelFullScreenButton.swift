import SwiftUI

/// Opens a boulder's photo over the whole screen.
struct PanelFullScreenButton: View {
    let action: () -> Void

    var body: some View {
        Button("Full screen", systemImage: "arrow.up.left.and.arrow.down.right", action: action)
            .labelStyle(.iconOnly)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.bwTextHeading)
            .frame(width: 38, height: 38)
            .background(.bwBgSurface, in: .circle)
            .overlay { Circle().strokeBorder(.bwBorder) }
            .bwShadow(.md)
    }
}
