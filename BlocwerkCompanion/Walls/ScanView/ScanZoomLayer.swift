import SwiftUI

/// The scan zoom over a panel photo, between the photo and the hold overlay: as the zoom grows the photo turns into
/// sharper imagery of the wall's 3D scan, rendered from the photo's own camera, so the holds stay on it. Laid out in
/// the same frame as the photo and the overlay and never animated, so the outlines cannot lag it through a pinch.
/// Transparent where the scan has no data; it takes no touches.
struct ScanZoomLayer: View {
    let wallId: UUID
    let panel: ScanViewPanel
    let size: CGSize
    /// A tile the scan view names is gone from the instance.
    var onMissingTile: @MainActor @Sendable () -> Void = {}

    @Environment(\.zoomViewport) private var viewport
    @Environment(\.displayScale) private var displayScale
    @Environment(\.wallDataSource) private var source
    @State private var loader: ScanTileLoader?

    var body: some View {
        let plan = ScanTilePlan(panel: panel)
        let strength = plan.strength(atZoom: viewport.zoom)
        ZStack(alignment: .topLeading) {
            if let loader, strength > 0 {
                ForEach(loader.drawn, id: \.self) { tile in
                    if let image = loader.images[tile.sha] {
                        let rect = plan.layerRect(of: tile.rect, in: size)
                        Image(uiImage: image).resizable()
                            .frame(width: rect.width, height: rect.height)
                            .offset(x: rect.minX, y: rect.minY)
                    }
                }
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .clipped()
        .opacity(strength)
        .transaction { $0.animation = nil }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onDisappear { loader?.clear() }
        .onChange(of: wanted(plan, strength: strength), initial: true) { _, tiles in
            guard let tiles else {
                loader?.clear()
                return
            }
            if loader == nil {
                let wallId = wallId, source = source, onMissingTile = onMissingTile
                loader = ScanTileLoader { sha in
                    await ScanViewAPI.file(wallId, sha: sha, source: source) { await onMissingTile() }
                }
            }
            loader?.want(tiles)
        }
    }

    /// The tiles the visible part needs at this zoom; nil while the scan does not show.
    private func wanted(_ plan: ScanTilePlan, strength: CGFloat) -> [ScanTile]? {
        guard strength > 0, let level = plan.level(shownWidth: size.width, displayScale: displayScale) else {
            return nil
        }
        return plan.tiles(level: level, area: plan.area(visible: viewport.visible))
    }
}
