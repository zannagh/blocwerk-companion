import SwiftUI

/// A wall's photos one at a time, as the web app's panel viewer: the photo with the hold overlay, the outdated chip,
/// a chevron to each neighbouring panel and, on the wall view, "Show all holds". On a boulder it draws the boulder's
/// holds alone and steps only to the panels carrying them.
struct PanelViewer: View {
    let wallId: UUID
    let grid: WallPanelGrid
    var start: WallPanel?
    /// A boulder's holds and roles; nil on the wall view.
    var roles: [UUID: HoldRole]?
    /// The panels a chevron may lead to (a boulder's), or nil for every neighbour.
    var stepsTo: Set<UUID>?

    @State private var panel: WallPanel?
    @State private var showsAllHolds = DebugLaunch.showsAllHolds
    @State private var zoom: CGFloat = 1

    var body: some View {
        if let shown = panel ?? start ?? grid.first {
            ZStack {
                photo(of: shown)
                PanelControls(
                    panel: shown, isWallView: roles == nil, showsAllHolds: $showsAllHolds,
                    step: { dCol, dRow in step(from: shown, dCol: dCol, dRow: dRow) },
                    go: { next in panel = next; zoom = 1 })
            }
            .clipShape(.rect(cornerRadius: BWRadius.card))
            .frame(minHeight: 120)
        } else {
            Text("No panels to show.")
                .bwFont(.small)
                .foregroundStyle(.bwTextSecondary)
                .padding(BWSpace.m)
        }
    }

    private func photo(of shown: WallPanel) -> some View {
        WallPhoto(
            wallId: wallId, sha: shown.sha, widths: zoom > 1.5 ? WallPhotoWidths.zoomed : WallPhotoWidths.panel
        ) { image in
            ZoomableArea(aspect: image.size.width / max(image.size.height, 1), zoom: $zoom) { size in
                ZStack {
                    Image(uiImage: image).resizable()
                    HoldOverlay(holds: holds(on: shown), roles: roles, drawsEveryHold: showsAllHolds)
                        .frame(width: size.width, height: size.height)
                }
            }
            .id(shown)
        }
        .accessibilityLabel("Wall panel \(shown.col),\(shown.row)")
    }

    private func holds(on shown: WallPanel) -> [HoldsDocumentHold] {
        guard let roles else {
            return grid.holds(on: shown)
        }
        return grid.boulderHolds(on: shown, holdIds: Set(roles.keys))
    }

    private func step(from shown: WallPanel, dCol: Int, dRow: Int) -> WallPanel? {
        guard let next = grid.neighbour(of: shown, dCol: dCol, dRow: dRow) else {
            return nil
        }
        if let stepsTo {
            return next.id.map(stepsTo.contains) == true ? next : nil
        }
        return next
    }
}
