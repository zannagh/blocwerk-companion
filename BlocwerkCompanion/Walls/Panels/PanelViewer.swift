import SwiftUI

/// A wall's photos one at a time, as the web app's panel viewer: the photo with the hold overlay, the outdated chip,
/// a chevron to each neighbouring panel and, on the wall view, "Show all holds". On a boulder it draws the boulder's
/// holds alone, steps only to the panels carrying them (also by a swipe), offers the focus dim and opens full
/// screen. A long press shows the magnifier; on the wall view a tap on a hold outlines it and says how many boulders
/// use it.
struct PanelViewer: View {
    let wallId: UUID
    let grid: WallPanelGrid
    var start: WallPanel?
    /// A boulder's holds and roles; nil on the wall view.
    var roles: [UUID: HoldRole]?
    /// The panels a chevron may lead to (a boulder's), or nil for every neighbour.
    var stepsTo: Set<UUID>?
    /// Offers the full-screen takeover (the boulder page, as on the web).
    var allowsFullScreen = false
    var isFullScreen = false
    /// Boulders per hold for the usage heat (the wall view); nil offers no heat.
    var usageCounts: [UUID: Int]?
    /// Whether the counts are complete; a tapped hold's words leave the number out otherwise.
    var knowsUsage = true
    /// The wall view draws the holds the last update did not find (an editor's choice).
    var showsKeptHolds = false

    @Environment(AppSettings.self) private var settings
    @Environment(\.wallDataSource) private var source
    @State private var scanView: ScanViewDocument?
    @State private var scanReload = ScanViewReload()
    @State private var panel: WallPanel?
    @State private var showsAllHolds = DebugLaunch.showsAllHolds
    @State private var zoom = DebugLaunch.panelZoom
    @State private var press = PanelPress()
    @GestureState private var pressing = false
    /// The tapped hold of the wall view.
    @State private var pick: HoldTapPick?
    @State private var showsFullScreen = false
    @State private var showsHeat = DebugLaunch.showsHeat
    @State private var showsHeatCounts = DebugLaunch.showsHeat
    @State private var opensFullScreen = DebugLaunch.opensFullScreen
    @AppStorage(BoulderFocusButton.key) private var focuses = false
    /// The shown photo's width over its height, for the holds' directions in words.
    @State private var photoAspect = 1.0

    private static let space = "panelViewer"

    var body: some View {
        if let shown = panel ?? start ?? grid.first {
            ZStack {
                photo(of: shown)
                PanelControls(
                    panel: shown, isWallView: roles == nil, showsAllHolds: $showsAllHolds,
                    step: { dCol, dRow in step(from: shown, dCol: dCol, dRow: dRow) },
                    go: { next in panel = next; zoom = 1 })
                if roles != nil || (allowsFullScreen && !isFullScreen) {
                    HStack(spacing: BWSpace.m) {
                        if roles != nil {
                            BoulderFocusButton(isOn: $focuses)
                        }
                        if allowsFullScreen && !isFullScreen {
                            fullScreenButton
                        }
                    }
                    .padding(BWSpace.m)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                }
                if let usageCounts {
                    PanelHeatControls(isOn: $showsHeat, showsCounts: $showsHeatCounts, max: usageCounts.values.max() ?? 0)
                }
            }
            .frame(minHeight: 120)
            .preference(key: PanelLensShownKey.self, value: press.lens != nil)
            .task {
                if let col = DebugLaunch.panelColumn, panel == nil {
                    panel = grid.panels.first { $0.col == col }
                }
                if opensFullScreen && allowsFullScreen {
                    opensFullScreen = false
                    showsFullScreen = true
                }
                if let again = DebugLaunch.lensAgainAt {
                    try? await Task.sleep(for: .seconds(10))
                    press = PanelPress(content: press.content, bounds: press.bounds)
                    try? await Task.sleep(for: .seconds(2))
                    press.show(at: again)
                }
            }
            .fullScreenCover(isPresented: $showsFullScreen) {
                PanelFullScreen(wallId: wallId, grid: grid, start: shown, roles: roles, stepsTo: stepsTo)
            }
            .task(id: wallId) {
                scanReload.reset()
                scanView = ScanViewAPI.savedDocument(wallId, source: source)
                scanView = await ScanViewAPI.document(wallId, source: source)
            }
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
            ZStack {
                ZoomableArea(
                    aspect: image.size.width / max(image.size.height, 1), zoom: $zoom, locksPan: press.lens != nil,
                    onTap: isTappable ? { point, size in tap(at: point, size: size, on: shown) } : nil
                ) { size in
                    ZStack {
                        Image(uiImage: image).resizable()
                            // The web's focus: brightness(0.4) saturate(0.475) on the photo, the outlines untouched.
                            .colorMultiply(Color(white: isDimmed ? 0.4 : 1))
                            .saturation(isDimmed ? 0.475 : 1)
                        if let scan = scanPanel(for: shown) {
                            // A changed scan view starts a new layer, so no tile of the old one stays under it.
                            ScanZoomLayer(wallId: wallId, panel: scan, size: size, onMissingTile: { reloadScanView() })
                                .id(scan)
                        }
                        HoldOverlay(holds: holds(on: shown), roles: roles, drawsEveryHold: showsAllHolds, showsKept: showsKeptHolds)
                            .frame(width: size.width, height: size.height)
                        if showsHeat, let usageCounts {
                            PanelHeatLayer(
                                holds: grid.holds(on: shown), counts: usageCounts, max: usageCounts.values.max() ?? 0,
                                aspect: image.size.width / max(image.size.height, 1), showsCounts: showsHeatCounts)
                                .frame(width: size.width, height: size.height)
                        }
                        if let pick {
                            HoldTapLayer(
                                pick: pick, size: size,
                                buttons: HoldTapButtons(
                                    left: step(from: shown, dCol: -1, dRow: 0) != nil,
                                    right: step(from: shown, dCol: 1, dRow: 0) != nil,
                                    up: step(from: shown, dCol: 0, dRow: -1) != nil,
                                    down: step(from: shown, dCol: 0, dRow: 1) != nil,
                                    showsHeat: showsHeat, isOutdated: shown.isOutdated))
                        }
                    }
                    .onGeometryChange(for: CGRect.self) { $0.frame(in: .named(Self.space)) } action: {
                        press.content = $0
                        photoAspect = $0.width / max($0.height, 1)
                        if let fraction = DebugLaunch.lensAt, press.lens == nil, roles != nil || isFullScreen {
                            press.show(at: fraction)
                        }
                    }
                }
                .id(shown)
                .clipShape(.rect(cornerRadius: isFullScreen ? 0 : BWRadius.card))
                if let lens = press.lens {
                    if let scan = scanPanel(for: shown), scan.camera != nil, let mesh = scanView?.mesh {
                        ScanLensOverlay(
                            wallId: wallId, image: image, point: lens, shown: press.content.size, holds: holds(on: shown),
                            roles: roles, bounds: press.lensArea, dial: settings.lensMagnification, panel: scan, mesh: mesh)
                    } else {
                        PanelLens(
                            image: image, point: lens, shown: press.content.size, holds: holds(on: shown), roles: roles,
                            bounds: press.lensArea, dial: settings.lensMagnification)
                    }
                }
            }
            .coordinateSpace(.named(Self.space))
            .onGeometryChange(for: CGRect.self) {
                // The viewer's own frame, cut to what its scroll view shows: the lens never leaves the image view.
                let own = CGRect(origin: .zero, size: $0.size)
                return own.intersection($0.bounds(of: .scrollView) ?? own)
            } action: { press.bounds = $0 }
            .simultaneousGesture(lensGesture)
            .simultaneousGesture(swipe(from: shown), including: roles != nil && zoom <= 1 ? .all : .subviews)
            .onChange(of: pressing) { _, now in
                if !now {
                    press = press.ended(at: .now)
                }
            }
        }
        .onChange(of: shown) { pick = nil }
        // A live reload keeps the pick, with what is known now.
        .onChange(of: grid) { pickAgain(on: shown) }
        .onChange(of: usageCounts) { pickAgain(on: shown) }
        .onChange(of: knowsUsage) { pickAgain(on: shown) }
        .accessibilityLabel("Wall panel \(shown.col),\(shown.row)")
        .accessibilityValue(pick?.words ?? pullWords(on: shown))
    }

    /// On a boulder, its holds' pull directions and squeeze axes in words (the photo's own aspect, as drawn).
    private func pullWords(on shown: WallPanel) -> String {
        guard let roles else {
            return ""
        }
        return HoldPullWords.summary(holds(on: shown), roles: roles, aspect: photoAspect) ?? ""
    }

    /// A tap on a hold tells about it on the wall view, where the boulders per hold are known.
    private var isTappable: Bool {
        roles == nil && usageCounts != nil
    }

    /// Outlines the hold under a tap; a tap beside every hold takes the outline away.
    private func tap(at point: CGPoint, size: CGSize, on shown: WallPanel) {
        guard press.isTap(at: .now) else {
            return
        }
        let holds = HoldTap(grid.holds(on: shown))
        pick = holds.hold(at: point, size: size).map { HoldTapPick($0, of: holds, counts: knowsUsage ? usageCounts : nil) }
        if let pick, !pick.words.isEmpty {
            AccessibilityNotification.Announcement(pick.words).post()
        }
    }

    private func pickAgain(on shown: WallPanel) {
        pick = pick?.again(in: grid.holds(on: shown), counts: knowsUsage ? usageCounts : nil)
    }

    /// Press and hold still for 450 ms to show the lens; it follows the finger and goes on release (or when the system
    /// cancels the touch). Moving more than 8 pt before it shows is a scroll or a pan, not a press; once it shows, the
    /// page and the carousel around it hold still (`PanelLensShownKey`), so a long drag keeps it.
    private var lensGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.space))
            .updating($pressing) { _, state, _ in state = true }
            .onChanged { value in
                press.track(value.location, from: value.startLocation)
                if press.armedAt == nil {
                    let started = Date()
                    press.armedAt = started
                    Task {
                        try? await Task.sleep(for: .milliseconds(450))
                        press.arm(started)
                    }
                }
            }
    }

    private var fullScreenButton: some View {
        Button("Full screen", systemImage: "arrow.up.left.and.arrow.down.right") { showsFullScreen = true }
            .labelStyle(.iconOnly)
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.bwTextHeading)
            .frame(width: 38, height: 38)
            .background(.bwBgSurface, in: .circle)
            .overlay { Circle().strokeBorder(.bwBorder) }
            .bwShadow(.md)
    }

    private var isDimmed: Bool {
        focuses && roles != nil
    }

    /// A swipe over a boulder's photo steps to the neighbouring panel carrying its holds, as the chevrons do; not
    /// while zoomed in (the drag pans) or while the magnifier is up. Up and down only in full screen. Touches in the
    /// left-edge strip are the swipe back's.
    private func swipe(from shown: WallPanel) -> some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .global)
            .onEnded { value in
                guard zoom <= 1, press.lens == nil,
                      let move = PanelSwipe.step(
                        translation: value.translation, predicted: value.predictedEndTranslation, allowsVertical: isFullScreen,
                        startX: value.startLocation.x),
                      let next = step(from: shown, dCol: move.dCol, dRow: move.dRow)
                else {
                    return
                }
                panel = next
                zoom = 1
            }
    }

    /// A tile is gone: the scan view is out of date, so it is asked for again (once per visit).
    private func reloadScanView() {
        let wallId = wallId, source = source
        scanReload.tileMissing {
            scanView = await ScanViewAPI.document(wallId, source: source)
        }
    }

    /// The scan zoom of the shown photo: made for it, or for the original it was cropped from.
    private func scanPanel(for shown: WallPanel) -> ScanViewPanel? {
        scanView?.panels.first { $0.panelId == shown.id && ($0.crop != nil || $0.photoSha == shown.sha) }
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
