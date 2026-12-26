import SwiftUI

/// The setter's hold picker on the panel grid: one panel at a time with chevrons, pinch and pan, tap a hold to
/// choose its role in the radial menu, and the count of picked holds below. It also opens full screen, as the
/// web's takeover, where tapping still picks holds.
struct HoldPickerView: View {
    let model: BoulderEditorModel
    let grid: WallPanelGrid
    var isFullScreen = false

    @Environment(\.wallDataSource) private var source
    @State private var scanView: ScanViewDocument?
    @State private var scanReload = ScanViewReload()
    @State private var tapped: (hold: HoldsDocumentHold, at: CGPoint)?
    @State private var zoom = DebugLaunch.panelZoom
    @State private var showsFullScreen = false
    @State private var opensFullScreen = DebugLaunch.opensFullScreen

    var body: some View {
        VStack(alignment: .leading, spacing: BWSpace.m) {
            if let shown = model.shownPanel ?? model.start ?? grid.first {
                ZStack {
                    photo(of: shown)
                    if tapped == nil {
                        PanelControls(
                            panel: shown, isWallView: false, showsAllHolds: .constant(false),
                            step: { grid.neighbour(of: shown, dCol: $0, dRow: $1) },
                            go: { next in
                                model.show(next)
                                tapped = nil
                                zoom = 1
                            })
                        if !isFullScreen {
                            fullScreenButton
                        }
                    } else {
                        // The menu may reach under the buttons, which would take its taps: they are away while it is open.
                        // Their room stays, so nothing around the photo moves.
                        Color.clear.allowsHitTesting(false)
                    }
                }
                .clipShape(.rect(cornerRadius: isFullScreen ? 0 : BWRadius.card))
            }
            Text(countLine)
                .bwFont(.small)
                .foregroundStyle(isFullScreen ? Color.white : .bwTextSecondary)
                .padding(.horizontal, isFullScreen ? BWSpace.xl : 0)
        }
        .onChange(of: model.shownPanel) {
            tapped = nil
            zoom = 1
        }
        .task {
            if opensFullScreen && !isFullScreen {
                opensFullScreen = false
                showsFullScreen = true
            }
        }
        .task(id: model.wallId) {
            scanReload.reset()
            scanView = ScanViewAPI.savedDocument(model.wallId, source: source)
            scanView = await ScanViewAPI.document(model.wallId, source: source)
        }
        .fullScreenCover(isPresented: $showsFullScreen) {
            HoldPickerFullScreen(model: model, grid: grid)
        }
    }

    private var countLine: String {
        let others = model.picksOnOtherPanels
        let elsewhere = others > 0 ? ", \(others) on other panels" : ""
        return "\(model.picks.count) selected\(elsewhere) · tap a hold to choose its role"
    }

    private var fullScreenButton: some View {
        Button("Pick holds in full screen", systemImage: "arrow.up.left.and.arrow.down.right") { showsFullScreen = true }
            .labelStyle(.iconOnly)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.bwTextHeading)
            .frame(width: 38, height: 38)
            .background(.bwBgSurface, in: .circle)
            .overlay { Circle().strokeBorder(.bwBorder) }
            .bwShadow(.md)
            .padding(BWSpace.m)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
    }

    private func photo(of shown: WallPanel) -> some View {
        WallPhoto(
            wallId: model.wallId, sha: shown.sha, widths: zoom > 1.5 ? WallPhotoWidths.zoomed : WallPhotoWidths.panel
        ) { image in
            ZoomableArea(aspect: image.size.width / max(image.size.height, 1), zoom: $zoom) { size in
                let holds = grid.pickable(on: shown, keeping: Set(model.picks.keys))
                ZStack {
                    Image(uiImage: image).resizable()
                    if let scan = scanView?.panel(for: shown) {
                        // As in the panel viewer: zoomed in, the scan's sharper picture lies over the photo.
                        ScanZoomLayer(wallId: model.wallId, panel: scan, size: size, onMissingTile: { reloadScanView() })
                            .id(scan)
                    }
                    PickerOverlay(
                        holds: holds, picks: model.picks, footColour: model.footColorOnly, tapped: tapped?.hold.id,
                        guessed: model.guessed)
                        .frame(width: size.width, height: size.height)
                        .contentShape(.rect)
                        .onTapGesture(coordinateSpace: .local) { point in
                            tapped = PickerOverlay.hold(at: point, in: size, among: holds).map { ($0, point) }
                        }
                    if let tapped {
                        menu(for: tapped.hold, at: tapped.at, in: size)
                    }
                }
                .onAppear {
                    if DebugLaunch.setterTapsFirst, tapped == nil, let first = holds.first {
                        tapped = (first, CGPoint(x: first.x * size.width, y: first.y * size.height))
                    }
                }
            }
            .id(shown)
        }
        .frame(minHeight: 160)
        .accessibilityLabel("Wall panel \(shown.col),\(shown.row)")
    }

    /// A tile is gone: the scan view is out of date, so it is asked for again (once per visit).
    private func reloadScanView() {
        let wallId = model.wallId, source = source
        scanReload.tileMissing {
            scanView = await ScanViewAPI.document(wallId, source: source)
        }
    }

    private func menu(for hold: HoldsDocumentHold, at point: CGPoint, in size: CGSize) -> some View {
        ClassifyMenu(
            point: point, size: size,
            current: model.picks[hold.id].map(HoldQuadrant.init),
            choose: { quadrant in
                model.choose(quadrant, for: hold.id)
                tapped = nil
            },
            remove: {
                model.remove(hold.id)
                tapped = nil
            },
            cancel: { tapped = nil })
    }
}
