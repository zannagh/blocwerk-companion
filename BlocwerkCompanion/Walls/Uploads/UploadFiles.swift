import Foundation

/// Where upload bodies and media copies live: Application Support, which survives the app being suspended (a temp
/// folder may be cleared while a background upload still waits for a connection). Never backed up, and readable after
/// the first unlock so a background send can run with the phone locked.
enum UploadFiles {
    static let protection = FileProtectionType.completeUntilFirstUserAuthentication

    static var directory: URL {
        var base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "Uploads")
        try? FileManager.default.createDirectory(
            at: base, withIntermediateDirectories: true, attributes: [.protectionKey: protection])
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? base.setResourceValues(values)
        return base
    }

    static func newBodyFile() -> URL {
        directory.appending(path: "\(UUID().uuidString.lowercased()).multipart")
    }

    /// A file in the uploads folder by name (jobs store the name, never an absolute path: the app's container path
    /// changes between installs and updates).
    static func file(named name: String) -> URL {
        directory.appending(path: name)
    }

    /// Makes a file written elsewhere (a copy of a clip) readable after the first unlock.
    static func protect(_ url: URL) {
        try? FileManager.default.setAttributes([.protectionKey: protection], ofItemAtPath: url.path(percentEncoded: false))
    }

    static func remove(_ file: URL) {
        try? FileManager.default.removeItem(at: file)
    }

    /// Deletes what no job refers to: a body or a copy left behind by a crash. Bookkeeping files stay.
    static func sweep(keeping names: Set<String>) {
        let kept = names.union(["uploads.json", "outcomes.json"])
        let entries = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for entry in entries where !kept.contains(entry.lastPathComponent) {
            remove(entry)
        }
    }
}
