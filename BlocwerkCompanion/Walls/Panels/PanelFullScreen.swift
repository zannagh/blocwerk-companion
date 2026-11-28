import SwiftUI

/// The web's full-screen takeover of the boulder photo: the same panel on black, turned with the phone, with ×.
struct PanelFullScreen: View {
    let wallId: UUID
    let grid: WallPanelGrid
    let start: WallPanel?
    let roles: [UUID: HoldRole]?
    let stepsTo: Set<UUID>?

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            PanelViewer(wallId: wallId, grid: grid, start: start, roles: roles, stepsTo: stepsTo, isFullScreen: true)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Button("Close full screen", systemImage: "xmark") { dismiss() }
                .labelStyle(.iconOnly)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(.black.opacity(0.55), in: .circle)
                .padding(BWSpace.l)
        }
        .accessibilityLabel("Wall panel in full screen")
    }
}
