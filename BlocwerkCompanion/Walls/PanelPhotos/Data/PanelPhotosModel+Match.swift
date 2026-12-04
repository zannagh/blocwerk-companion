import Foundation
import UIKit

/// Comparing the photo asked about with the panels' old photos.
extension PanelPhotosModel {
    /// How different the photo is from each old photo; nothing when that failed or took too long, which is logged.
    func distances(
        _ photo: String, plan: PanelPhotoPlan, source: (any WallDataSource)?
    ) async -> [PanelCell: Double] {
        guard let source, let store, plan.livePlaces.count > 1 else {
            return [:]
        }
        let (results, result) = AsyncStream.makeStream(of: Result<[PanelCell: Double], any Error>.self)
        let compare = Task {
            do {
                let references = try await references(plan, source: source)
                result.yield(.success(try await matcher.distances(from: store.url(photo), to: references)))
            } catch {
                result.yield(.failure(error))
            }
        }
        let limit = Task {
            try? await Task.sleep(for: matchLimit)
            result.yield(.failure(PanelMatchError.tooSlow))
        }
        defer {
            compare.cancel()
            limit.cancel()
        }
        var first = results.makeAsyncIterator()
        switch await first.next() {
        case .success(let found):
            PanelMatchLog.compared(found)
            return found
        case .failure(let error):
            PanelMatchLog.failed(error)
            return [:]
        case nil:
            return [:]
        }
    }

    private func references(_ plan: PanelPhotoPlan, source: any WallDataSource) async throws -> [PanelCell: Data] {
        var found: [PanelCell: UIImage] = [:]
        for place in plan.livePlaces {
            try Task.checkCancellation()
            guard let sha = place.sha, let image = await WallImageCache.shared.image(
                wallId: wallId, sha: sha, widths: WallPhotoWidths.zoomed, source: source)
            else {
                throw PanelMatchError.missingReferences
            }
            found[place.cell] = image.image
        }
        return try await Self.jpegs(found)
    }

    /// Off the main thread: a large photo takes a moment to turn into a JPEG.
    @concurrent
    private nonisolated static func jpegs(_ images: [PanelCell: UIImage]) async throws -> [PanelCell: Data] {
        var found: [PanelCell: Data] = [:]
        for (cell, image) in images {
            try Task.checkCancellation()
            guard let data = image.jpegData(compressionQuality: 0.95) else {
                throw PanelMatchError.missingReferences
            }
            found[cell] = data
        }
        return found
    }
}
