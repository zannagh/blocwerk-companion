import UIKit

/// The tiles of one panel's scan zoom on their way to the screen. A tile shows as soon as it has loaded; the tiles of
/// an earlier plan stay under it until every tile of the new one has loaded or failed, and then go, with their images.
@MainActor
@Observable
final class ScanTileLoader {
    private(set) var images: [String: UIImage] = [:]
    private(set) var kept: [ScanTile] = []
    private var plan: [ScanTile] = []
    private var failed: Set<String> = []
    private var loading: Set<String> = []
    private let fetch: @Sendable (String) async -> Data?

    init(fetch: @escaping @Sendable (String) async -> Data?) {
        self.fetch = fetch
    }

    /// What to draw, coarse levels first: the kept tiles and the loaded ones of the plan.
    var drawn: [ScanTile] {
        let wanted = Set(plan)
        let shown = kept.filter { !wanted.contains($0) } + plan.filter { images[$0.sha] != nil }
        return shown.filter { images[$0.sha] != nil }.sorted { $0.level < $1.level }
    }

    func want(_ tiles: [ScanTile]) {
        plan = tiles
        for tile in tiles where images[tile.sha] == nil && !failed.contains(tile.sha) && !loading.contains(tile.sha) {
            loading.insert(tile.sha)
            Task { await load(tile.sha) }
        }
        settle()
    }

    func clear() {
        plan = []
        kept = []
        images = [:]
    }

    private func load(_ sha: String) async {
        let data = await fetch(sha)
        let image = await data.flatMap(UIImage.init(data:))?.byPreparingForDisplay()
        loading.remove(sha)
        if let image {
            images[sha] = image
        } else {
            failed.insert(sha)
        }
        settle()
    }

    /// Once the plan is complete, drops every tile and image outside it.
    private func settle() {
        guard plan.allSatisfy({ images[$0.sha] != nil || failed.contains($0.sha) }) else {
            return
        }
        kept = plan
        let shas = Set(plan.map(\.sha))
        images = images.filter { shas.contains($0.key) }
    }
}
