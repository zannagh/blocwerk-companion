import Foundation
import Observation

/// A wall's gallery, 24 tiles at a time as the web card shows them: pages of the instance's tile list (snapshots, the
/// current and earlier photos), or the `gallery` document's snapshots where the instance has no such list (a 404); any
/// other failure is shown.
@MainActor
@Observable
final class GalleryModel {
    static let pageSize = 24

    private(set) var state = ActivityLoadState<GalleryDocument?>.loading
    private(set) var shownCount = GalleryModel.pageSize
    /// The tiles read from the instance's list; nil when the document is shown.
    private(set) var tiles: [GalleryDocumentImage]?
    private(set) var tilesHaveMore = false
    private(set) var loadingMore = false
    /// Why the last "Load more" did not load; nil once one did.
    private(set) var moreFailure: String?

    /// Photos the reader reported, left out of the grid and the lightbox.
    var hidden: Set<UUID> = []
    /// The pictures of earlier photos removed from here, left out even if a page read before still brings one.
    private var removedShas: Set<String> = []

    var images: [GalleryDocumentImage] {
        if let tiles {
            return tiles.filter(isShown)
        }
        if case .loaded(let document?) = state {
            return document.images.filter(isShown)
        }
        return []
    }

    private func isShown(_ image: GalleryDocumentImage) -> Bool {
        !hidden.contains(image.id) && !(image.sha.map(removedShas.contains) ?? false)
    }

    var shown: ArraySlice<GalleryDocumentImage> {
        tiles == nil ? images.prefix(shownCount) : images[...]
    }

    var hasMore: Bool {
        tiles == nil ? images.count > shownCount : tilesHaveMore
    }

    func load(_ wallId: UUID, from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to see the gallery.")
            return
        }
        do {
            // Only an instance without the list (nil, its 404) shows the document; any other failure is shown.
            if let page = try await source.galleryPage(wallId, skip: 0, take: Self.pageSize) {
                tiles = page
                tilesHaveMore = page.count == Self.pageSize
                state = .loaded(GalleryDocument(v: 1, wallId: wallId, images: []))
                return
            }
            tiles = nil
            state = .loaded(try await source.gallery(wallId))
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            state = .failed(WallListModel.message(for: error))
        }
    }

    /// The web's "Load more": the next page from the instance, or 24 more of the document.
    func showMore(_ wallId: UUID, from source: (any WallDataSource)?) async {
        guard let tiles else {
            shownCount += Self.pageSize
            return
        }
        guard !loadingMore, let source else {
            return
        }
        loadingMore = true
        defer { loadingMore = false }
        let page: [GalleryDocumentImage]
        do {
            page = try await source.galleryPage(wallId, skip: tiles.count, take: Self.pageSize) ?? []
            moreFailure = nil
        } catch is CancellationError {
            return
        } catch {
            moreFailure = WallListModel.message(for: error)
            return
        }
        let known = Set(tiles.map(\.id))
        self.tiles = tiles + page.filter { !known.contains($0.id) }
        tilesHaveMore = page.count == Self.pageSize
    }

    /// A removed earlier photo leaves the grid at once, with every other tile of the same picture. The pages shown are then
    /// read again: the instance drops the same photo's crop or original too, which has another hash.
    func remove(sha: String, _ wallId: UUID, from source: (any WallDataSource)?) async {
        removedShas.insert(sha)
        guard let shown = tiles, let source else {
            return
        }
        var fresh: [GalleryDocumentImage] = []
        repeat {
            guard let page = try? await source.galleryPage(wallId, skip: fresh.count, take: Self.pageSize) else {
                return
            }
            fresh += page
            tilesHaveMore = page.count == Self.pageSize
        } while tilesHaveMore && fresh.count < shown.count
        tiles = fresh
    }

    /// A deleted photo leaves the grid where it is, without reading the pages again.
    func remove(_ id: UUID) {
        tiles?.removeAll { $0.id == id }
        if case .loaded(let document?) = state, tiles == nil {
            state = .loaded(GalleryDocument(v: document.v, wallId: document.wallId, images: document.images.filter { $0.id != id }))
        }
    }
}
