import UIKit

/// The loaded tiles over the photo, coarse ones first. It lies in the photo's frame and takes no touches.
final class HoldSharpTiles: UIView {
    /// By place, not by image: two places of a plain wall can have the very same tile.
    private var views: [ScanTile: UIImageView] = [:]

    override init(frame: CGRect) {
        super.init(frame: frame)
        clipsToBounds = true
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("not used")
    }

    func show(_ tiles: [ScanTile], images: [String: UIImage], plan: ScanTilePlan?) {
        let wanted = Set(tiles)
        for (tile, view) in views where !wanted.contains(tile) {
            view.removeFromSuperview()
            views[tile] = nil
        }
        for (place, tile) in tiles.enumerated() {
            let view = views[tile] ?? UIImageView()
            views[tile] = view
            view.image = images[tile.sha]
            view.frame = plan?.layerRect(of: tile.rect, in: bounds.size) ?? .zero
            insertSubview(view, at: place)
        }
    }
}
