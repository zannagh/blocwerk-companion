import Foundation

/// The lists a package had before the recovery changed them, kept beside it until its upload is done or it is deleted.
/// Hidden files: listed nowhere, not uploaded, not exported.
enum RecoveryBackup {
    static let manifestName = ".manifest-before.json"
    static let journalName = ".frames-before.jsonl"

    /// Before the new manifest is written. The first one kept is the one from the recording; it stays.
    static func keepManifest(of package: PackageWriter) throws {
        guard package.size(manifestName) == 0 else {
            return
        }
        try package.write(Data(contentsOf: package.url(CaptureManifest.fileName)), to: manifestName)
    }

    /// After the new manifest is written: the journal is done with, but holds the only other copy of the frames' places.
    static func keepJournal(of package: PackageWriter) {
        guard package.size(FrameJournal.fileName) > 0 else {
            return
        }
        try? FileManager.default.removeItem(at: package.url(journalName))
        try? FileManager.default.moveItem(at: package.url(FrameJournal.fileName), to: package.url(journalName))
    }

    /// The instance has the whole scan.
    static func remove(from folder: URL) {
        for name in [manifestName, journalName] {
            try? FileManager.default.removeItem(at: folder.appending(path: name))
        }
    }
}
