import Foundation
import Observation

/// A wall's gallery: loads the document and shows it 24 images at a time, as the web card does.
@MainActor
@Observable
final class GalleryModel {
    static let pageSize = 24

    private(set) var state = ActivityLoadState<GalleryDocument?>.loading
    private(set) var shownCount = GalleryModel.pageSize

    var images: [GalleryDocumentImage] {
        if case .loaded(let document?) = state {
            return document.images
        }
        return []
    }

    var shown: ArraySlice<GalleryDocumentImage> {
        images.prefix(shownCount)
    }

    var hasMore: Bool {
        images.count > shownCount
    }

    func load(_ wallId: UUID, from source: (any WallDataSource)?) async {
        guard let source else {
            state = .failed("Sign in to see the gallery.")
            return
        }
        do {
            state = .loaded(try await source.gallery(wallId))
        } catch is CancellationError {
            return
        } catch let error as URLError where error.code == .cancelled {
            return
        } catch {
            state = .failed(WallListModel.message(for: error))
        }
    }

    func showMore() {
        shownCount += Self.pageSize
    }
}
