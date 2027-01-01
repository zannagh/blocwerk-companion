import Foundation

/// A finished scan can give up its pictures and keep its model.
extension HoldScanLibrary {
    /// Only with the model on disk, and not while this scan is computed or waits its turn.
    func canDeletePictures(of id: UUID) -> Bool {
        guard let item = item(id), item.hasModel, item.record.picturesAway == nil, item.pictureBytes > 0,
              progress?.id != id, !waiting.contains(id) else {
            return false
        }
        return [item.folder.model, item.shownModel].allSatisfy { FileManager.default.fileExists(atPath: $0.path) }
    }

    func deletePictures(of id: UUID) {
        guard canDeletePictures(of: id), let item = item(id) else {
            return
        }
        var record = item.record
        record.picturesAway = .deleted
        // It was about computing, which is over.
        record.problem = nil
        do {
            // The record first: an app that ends in the middle finishes the deletion when it reads it.
            try item.folder.write(record)
            try store.removePictures(of: item.folder)
        } catch {
            errorMessage = error.localizedDescription
        }
        reload()
    }
}
