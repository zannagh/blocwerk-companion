import Foundation
import Synchronization

/// The owners of the saved scans, by folder name, in one JSON file in Application Support.
struct ScanOwners: Sendable {
    static let app = ScanOwners(file: .applicationSupportDirectory.appending(path: "ScanUploads/owners.json"))

    private static let busy = Mutex(())

    let file: URL

    func all() -> [String: ScanOwner] {
        Self.busy.withLock { _ in read() ?? [:] }
    }

    /// `owner` nil takes the scan off the list.
    func set(_ owner: ScanOwner?, for folderName: String) {
        change { $0[folderName] = owner }
    }

    /// Once the instance has named the account, and with every new key: the reader's scans carry both.
    func signIn(_ reader: MarkReader, instance: String) {
        guard reader.accountId != nil else {
            return
        }
        change { owners in
            for (name, owner) in owners where owner.instance == instance && reader.owns(owner) {
                owners[name]?.setOwner(reader)
            }
        }
    }

    private func change(_ body: (inout [String: ScanOwner]) -> Void) {
        Self.busy.withLock { _ in
            // Never written over a list that is there and cannot be read: every other scan would become nobody's.
            guard let before = read() else {
                return
            }
            var owners = before
            body(&owners)
            guard owners != before else {
                return
            }
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? JSONEncoder().encode(owners).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        }
    }

    /// Empty without a file; nil when there is one and it cannot be read.
    private func read() -> [String: ScanOwner]? {
        guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
            return [:]
        }
        return (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode([String: ScanOwner].self, from: $0) }
    }
}
