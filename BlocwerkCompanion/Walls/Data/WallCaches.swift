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

    /// Forgets everything kept for `instance`: documents and photos, on disk and in memory, the feed cursor, and the
    /// mark writes not sent yet (they were made by the account that signed out; another must never send them).
    @MainActor
    static func clear(for instance: URL) {
        let partition = partition(for: instance)
        documents(for: instance).removeAll()
        images(partition: partition).removeAll()
        WallImageCache.shared.removeAll()
        UserDefaults.standard.removeObject(forKey: "meChangesCursor-\(partition)")
        MarkQueues.discard(partition)
    }
}
