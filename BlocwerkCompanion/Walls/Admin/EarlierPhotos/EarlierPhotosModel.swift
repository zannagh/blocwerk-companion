import Foundation
import Observation

/// A wall's earlier photos and the removal of one. The list shows only what the instance said, and what a removal did
/// not reach is said after every one.
@MainActor
@Observable
final class EarlierPhotosModel {
    let wallId: UUID
    /// Nil until read, and where the instance does not offer it.
    private(set) var photos: [EarlierPhoto]?
    private(set) var readFailed = false
    /// The instance answered that this reader has no such list (any more).
    private(set) var isNotOffered = false
    /// The photo the question is about.
    private(set) var asked: EarlierPhoto?
    /// The list is read again before the question.
    private(set) var isAsking = false
    private(set) var isRemoving = false
    /// Why the asked photo was not removed.
    private(set) var failure: String?
    /// What to know after a removal.
    private(set) var note: String?
    /// Counts reads: only the newest one's answer is shown.
    @ObservationIgnored private var generation = 0

    init(wallId: UUID) {
        self.wallId = wallId
    }

    /// The photos under the update that replaced them, the newest first.
    var updates: [[EarlierPhoto]] {
        Dictionary(grouping: photos ?? [], by: \.replacedBy).sorted { $0.key > $1.key }.map(\.value)
    }

    /// True when this read's answer is the one shown now.
    @discardableResult
    func load(from service: (any EarlierPhotoService)?) async -> Bool {
        guard let service else {
            return false
        }
        generation += 1
        let asked = generation
        do {
            let answer = try await service.photos(wallId: wallId)
            guard asked == generation, !Task.isCancelled else {
                return false
            }
            photos = answer
            isNotOffered = answer == nil
            readFailed = false
            return true
        } catch {
            guard asked == generation, !Task.isCancelled else {
                return false
            }
            readFailed = true
            return false
        }
    }

    /// Asks about the photo as the instance has it now: a list from before the last update would leave out that removing
    /// the photo ends its undo. No question when that can't be read, or when the photo can't be removed any more.
    func ask(_ photo: EarlierPhoto, with service: (any EarlierPhotoService)?) async {
        guard photo.canBeRemoved, service != nil, !isRemoving, !isAsking else {
            return
        }
        isAsking = true
        failure = nil
        defer { isAsking = false }
        // The same entry with another picture is not what the reader looked at.
        guard await load(from: service), let current = current(photo), current.canBeRemoved, current.sha == photo.sha else {
            return
        }
        asked = current
    }

    /// The list's entry with the very picture a gallery tile shows, while it can be removed. By the picture's hash, never by
    /// place or date: a tile's own id is not in the list when a panel has the same picture, and the instance removes by the
    /// picture too.
    func removable(_ image: GalleryDocumentImage) -> EarlierPhoto? {
        guard image.kind == .resetPhoto, let sha = image.sha else {
            return nil
        }
        return photos?.first { $0.sha == sha && $0.canBeRemoved }
    }

    /// The photo in the list as it was read last.
    private func current(_ photo: EarlierPhoto) -> EarlierPhoto? {
        photos?.first { $0.id == photo.id && $0.kind == photo.kind }
    }

    /// Not while a removal is under way: its answer belongs to this question.
    func dismiss() {
        guard !isRemoving else {
            return
        }
        asked = nil
        failure = nil
    }

    /// Removes the asked photo for good. `forget` drops this iPhone's own copies; it runs only once the instance said that
    /// the photo is gone: by its answer, or by its list when the answer was lost.
    func remove(with service: (any EarlierPhotoService)?, forget: () async -> Void) async {
        guard let photo = asked, let service, !isRemoving else {
            return
        }
        isRemoving = true
        failure = nil
        note = nil
        defer { isRemoving = false }
        do {
            let removal = try await service.remove(wallId: wallId, photo)
            await finish(removal.scanOriginalStays, with: service, forget: forget)
        } catch {
            await load(from: service)
            // The answer was lost, but the photo is gone: that is what was asked for.
            if current(photo)?.removedAt != nil {
                await finish(nil, with: nil, forget: forget)
            } else {
                failure = Self.message(for: error)
            }
        }
    }

    private func finish(_ scanOriginalStays: Bool?, with service: (any EarlierPhotoService)?, forget: () async -> Void) async {
        note = EarlierPhotoText.removed(scanOriginalStays: scanOriginalStays)
        asked = nil
        await forget()
        await load(from: service)
    }

    private static func message(for error: any Error) -> String {
        switch error {
        case APIError.rejected(let message): message
        case APIError.rateLimited, APIError.status(429): "Too many tries. Try again later."
        case APIError.unauthorized: "Sign in again to remove the photo."
        case APIError.status: "The photo could not be removed. Try again."
        default: "No answer arrived, so the photo may or may not be removed. Try again."
        }
    }
}
