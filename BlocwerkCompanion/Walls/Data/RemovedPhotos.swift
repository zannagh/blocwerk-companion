import Foundation
import Synchronization

/// The photos a wall's admin removed for good, usually because somebody can be seen on them: the wall's index names them
/// by sha (`removedPhotos`), and every copy this iPhone keeps goes. Only the caches are touched; what a person took or
/// wrote and has not sent yet lies elsewhere and stays.
enum RemovedPhotos {
    /// What the last read index of each wall named, by photo folder and wall.
    private static let named = Mutex<[String: Set<String>]>([:])

    /// Deletes every copy of `shas`, as an index of `wallId` names them (nil: it names none). A photo's files go each
    /// time, in every reader's folder. The first time a photo is named, so does all that cannot be told apart by its sha:
    /// the scan files (a zoom tile does not say which photo it was made for), the pictures in memory and `http`, the
    /// system's store of answers. What was already done is noted beside the documents, last, so an interrupted run is
    /// done again.
    static func forget(
        _ shas: [String]?, of wallId: UUID, in folders: WallCacheFolders, http: [URLCache], memory: WallMemoryCaches = .shared
    ) {
        let removed = Set((shas ?? []).filter(WallPaths.isSha))
        // Before the files go: a download that ends after this drops its own (`isRemoved`).
        named.withLock { $0[key(wallId, folders.images)] = removed }
        let note = "removed-\(WallPaths.id(wallId)).json"
        let done = folders.documents.data(for: note).flatMap { try? JSONDecoder().decode(Set<String>.self, from: $0) } ?? []
        if !removed.isEmpty {
            deletePhotos(removed, besides: folders.images)
        }
        if !removed.isSubset(of: done) {
            ScanFileGenerations.removeAll(folders.scanFiles)
            memory.images.removeAll()
            http.forEach { $0.removeAllCachedResponses() }
        }
        if removed != done, let data = try? JSONEncoder().encode(removed) {
            folders.documents.save(data, for: note)
        }
    }

    /// Whether the wall's index named `sha` as removed: a copy that arrives now is not kept.
    static func isRemoved(_ sha: String, of wallId: UUID, in images: ShaFileStore) -> Bool {
        named.withLock { $0[key(wallId, images)]?.contains(sha) ?? false }
    }

    /// The photos' files, in every width, in `images` and in the folders beside it (the demo's, a public wall's, another
    /// instance's): the sha is the photo itself, whoever read it.
    private static func deletePhotos(_ shas: Set<String>, besides images: ShaFileStore) {
        let files = FileManager.default
        let all = (try? files.contentsOfDirectory(
            at: images.folder.deletingLastPathComponent(), includingPropertiesForKeys: nil)) ?? []
        for folder in all {
            for name in (try? files.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
            where shas.contains(String(name.prefix(64))) {
                try? files.removeItem(at: folder.appending(path: name, directoryHint: .notDirectory))
            }
        }
    }

    private static func key(_ wallId: UUID, _ images: ShaFileStore) -> String {
        "\(images.folder.path(percentEncoded: false))|\(WallPaths.id(wallId))"
    }
}
