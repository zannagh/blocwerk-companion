import Observation
import UIKit

/// The sharp picture of the wall's 3D scan in the editor, as on the website: the photo opens plain and turns sharp as it
/// is zoomed in. It lies between the photo and the holds, and once more inside the picked hold under a highlight.
@MainActor
final class HoldSharpPicture {
    let view = HoldSharpTiles()
    let pickedView = HoldSharpTiles()
    private(set) var source: HoldSharpSource?
    private(set) var loader: ScanTileLoader?
    private var wanted: [ScanTile] = []
    private var viewport: StageViewport?
    /// The zoom the photo opens at, and the stage width it was read for.
    private var opening: (width: CGFloat, zoom: CGFloat)?
    private var isWatching = false
    /// The stage is not in a window: nothing is loaded or held.
    private var isAway = false
    private let retryAfter: TimeInterval

    init(retryAfter: TimeInterval = 15) {
        self.retryAfter = retryAfter
    }

    func show(_ next: HoldSharpSource?) {
        guard next != source else {
            return
        }
        drop()
        source = next
        loader = next.map { ScanTileLoader(retryAfter: retryAfter, fetch: $0.fetch) }
        isWatching = false
        viewport.map(follow)
    }

    /// The editor was left or covered: every load and retry stops and the tiles go.
    func leave() {
        isAway = true
        wanted = []
        loader?.clear()
        draw()
    }

    /// Back in a window: the tiles of what is in sight are asked for again.
    func comeBack() {
        guard isAway else {
            return
        }
        isAway = false
        viewport.map(follow)
    }

    /// Puts the picture where the photo is and asks for the tiles of what is in sight.
    func follow(_ next: StageViewport) {
        viewport = next
        view.frame = next.frame
        pickedView.frame = CGRect(origin: .zero, size: next.size)
        guard !isAway, let source, let loader else {
            return
        }
        let plan = ScanTilePlan(panel: source.panel)
        let strength = plan.strength(atZoom: next.zoom, openedAt: openingZoom(next), most: StageViewport.maxZoom)
        view.alpha = strength
        pickedView.alpha = strength
        let level = plan.level(shownWidth: next.size.width, displayScale: view.traitCollection.displayScale)
        guard strength > 0, let level else {
            if !wanted.isEmpty {
                wanted = []
                loader.clear()
                draw()
            }
            return
        }
        let tiles = plan.tiles(level: level, area: plan.area(visible: Self.visible(next)))
        if tiles != wanted {
            wanted = tiles
            loader.want(tiles)
        }
        draw()
    }

    /// The part of the photo in the stage, as shares of it.
    static func visible(_ viewport: StageViewport) -> CGRect {
        let seen = CGRect(origin: .zero, size: viewport.view).intersection(viewport.frame)
        guard !seen.isNull, viewport.size.width > 0, viewport.size.height > 0 else {
            return .zero
        }
        let from = viewport.normalized(seen.origin)
        return CGRect(x: from.x, y: from.y, width: seen.width / viewport.size.width, height: seen.height / viewport.size.height)
    }

    private func drop() {
        loader?.clear()
        wanted = []
        loader = nil
        source = nil
        draw()
    }

    /// A card changes the stage's height, not the picture's zoom: only another width reads it anew. A turned phone keeps
    /// its zoom, so the opening zoom never drops: the scan would show without anyone having zoomed in.
    private func openingZoom(_ viewport: StageViewport) -> CGFloat {
        if let opening, opening.width == viewport.view.width {
            return opening.zoom
        }
        let fresh = StageViewport.opening(photo: viewport.photo, view: viewport.view).zoom
        let zoom = max(fresh, opening?.zoom ?? fresh)
        opening = (viewport.view.width, zoom)
        return zoom
    }

    private func draw() {
        guard let source, let loader else {
            view.show([], images: [:], plan: nil)
            pickedView.show([], images: [:], plan: nil)
            return
        }
        let plan = ScanTilePlan(panel: source.panel)
        let tiles = isWatching ? loader.drawn : watched(loader)
        view.show(tiles, images: loader.images, plan: plan)
        pickedView.show(tiles, images: loader.images, plan: plan)
    }

    /// The tiles to draw, and word of the next one that comes or goes. One watch at a time, however often the photo moves.
    private func watched(_ loader: ScanTileLoader) -> [ScanTile] {
        isWatching = true
        return withObservationTracking {
            loader.drawn
        } onChange: { [weak self] in
            Task { @MainActor in
                self?.isWatching = false
                self?.draw()
            }
        }
    }
}
