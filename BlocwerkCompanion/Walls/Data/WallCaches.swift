import CryptoKit
import Foundation

/// The wall caches on disk, one folder per instance (by its normalised address), so two instances never share a
/// document or a photo, and signing out of one clears only its own.
enum WallCaches {
    static func partition(for instance: URL) -> String {
        let normalised = KeychainCredentialStore.account(for: instance)
        return SHA256.hash(data: Data(normalised.utf8)).prefix(12).map { String(format: "%02x", $0) }.joined()
    }

    static func documents(for instance: URL) -> ShaFileStore {
        ShaFileStore(name: "wall-documents/\(partition(for: instance))")
    }

    static func images(partition: String) -> ShaFileStore {
        ShaFileStore(name: "wall-images/\(partition)")
    }

    /// What the scan files may take on disk; past it the least recently used go.
    static let scanFilesCapBytes = 500 * 1024 * 1024

    /// The scan zoom tiles, mesh pieces and texture, and the scan view documents.
    static func scanFiles(partition: String) -> ShaFileStore {
        ShaFileStore(name: "scan-files/\(partition)")
    }

    /// Forgets everything kept for `instance`: documents, photos and scan files, on disk and in memory, and the feed cursor.
    /// An explicit sign-out also discards the mark writes and panel photos not sent yet; a key that stopped working (a 401) keeps
    /// them for the same account's next sign-in (each write is sent only by the account that made it).
    @MainActor
    static func clear(for instance: URL, discardingQueue: Bool) {
        let partition = partition(for: instance)
        documents(for: instance).removeAll()
        images(partition: partition).removeAll()
        ScanFileGenerations.removeAll(scanFiles(partition: partition))
        WallImageCache.shared.removeAll()
        HoldProductImages.shared.removeAll()
        UserDefaults.standard.removeObject(forKey: "meChangesCursor-\(partition)")
        SessionStore(partition: partition).save(nil)
        if discardingQueue {
            MarkQueues.discard(partition)
            PanelPhotosModels.discard(partition: partition)
        }
    }
}
