import CryptoKit
import Foundation

/// The wall caches on disk, one folder per instance (by its normalised address), so two instances never share a
/// document or a photo, and signing out of one clears only its own.
enum WallCaches {
    static func partition(for instance: URL) -> String {
        let normalised = KeychainCredentialStore.account(for: instance)
        return SHA256.hash(data: Data(normalised.utf8)).prefix(12).map { String(format: "%02x", $0) }.joined()
    }

    /// The cache identity of an instance's demo wall (`demo@host`): its files sit beside, never inside, the folders of
    /// an account signed in on the same instance.
    static func demoPartition(for instance: URL) -> String {
        let host = instance.host()?.lowercased() ?? "instance"
        return "demo@" + (instance.port.map { "\(host):\($0)" } ?? host)
    }

    /// A cache folder by name, under the app's caches or (tests) under `root`.
    static func store(_ name: String, root: URL? = nil) -> ShaFileStore {
        guard let root else {
            return ShaFileStore(name: name)
        }
        return ShaFileStore(folder: root.appending(path: name, directoryHint: .isDirectory))
    }

    /// The demo wall's folders for `instance`, under the app's caches or (tests) under `root`.
    static func demoFolders(for instance: URL, root: URL? = nil) -> WallCacheFolders {
        let partition = demoPartition(for: instance)
        return WallCacheFolders(
            documents: store("wall-documents/\(partition)", root: root),
            scanFiles: store("scan-files/\(partition)", root: root),
            images: store("wall-images/\(partition)", root: root))
    }

    /// Forgets what the demo wall of `instance` left: documents, photos and scan files, on disk and in memory. A
    /// signed-in account's cache stays.
    static func clearDemo(for instance: URL, root: URL? = nil, memory: WallMemoryCaches = .shared) {
        clearDemo(demoFolders(for: instance, root: root), memory: memory)
    }

    static func clearDemo(_ folders: WallCacheFolders, memory: WallMemoryCaches = .shared) {
        folders.documents.removeAll()
        folders.images.removeAll()
        ScanFileGenerations.removeAll(folders.scanFiles)
        memory.removeAll()
    }

    static func documents(for instance: URL) -> ShaFileStore {
        ShaFileStore(name: "wall-documents/\(partition(for: instance))")
    }

    static func images(partition: String, root: URL? = nil) -> ShaFileStore {
        store("wall-images/\(partition)", root: root)
    }

    /// What the scan files may take on disk; past it the least recently used go.
    static let scanFilesCapBytes = 500 * 1024 * 1024

    /// The scan zoom tiles, mesh pieces and texture, and the scan view documents.
    static func scanFiles(partition: String) -> ShaFileStore {
        ShaFileStore(name: "scan-files/\(partition)")
    }

    /// Forgets everything kept for `instance`: documents, photos and scan files, on disk and in memory, and the feed cursor.
    /// An explicit sign-out (`reader`) also deletes that account's mark writes not sent yet, its unsaved training and its panel photos; a key that
    /// stopped working (a 401) keeps them for the same account's next sign-in.
    @MainActor
    static func clear(for instance: URL, signingOut reader: LeavingReader? = nil) {
        let partition = partition(for: instance)
        documents(for: instance).removeAll()
        images(partition: partition).removeAll()
        ScanFileGenerations.removeAll(scanFiles(partition: partition))
        WallImageCache.shared.removeAll()
        HoldProductImages.shared.removeAll()
        ProductModelStore(partition: partition).removeAll()
        UserDefaults.standard.removeObject(forKey: "meChangesCursor-\(partition)")
        SessionStore(partition: partition).save(nil)
        if let reader {
            MarkQueues.signOut(reader.marks, of: partition)
            TrainingDraftStore().signOut(reader.marks, instance: partition)
            PanelPhotosModels.signOut(reader.photos, of: partition)
        }
    }
}
