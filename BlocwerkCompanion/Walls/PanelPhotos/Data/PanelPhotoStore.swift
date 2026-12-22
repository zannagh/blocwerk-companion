import CryptoKit
import Foundation

/// The wall updates being prepared, one folder per wall with the photos and `draft.json`. Photos are the reader's only
/// copy, so they live in Application Support (never purged), outside backups.
struct PanelPhotoStore: Sendable {
    let folder: URL

    static var root: URL {
        URL.applicationSupportDirectory.appending(path: "PanelPhotos", directoryHint: .isDirectory)
    }

    init(folder: URL) {
        self.folder = folder
    }

    init(partition: String, wallId: UUID) {
        self.init(folder: Self.root.appending(path: "\(partition)/\(WallPaths.id(wallId))", directoryHint: .isDirectory))
    }

    func load() -> PanelPhotoDraft? {
        guard let data = try? Data(contentsOf: url("draft.json")) else {
            return nil
        }
        return try? JSONDecoder().decode(PanelPhotoDraft.self, from: data)
    }

    /// There is a list of photos, readable or not. Without one the app ended before it was written.
    var hasList: Bool {
        FileManager.default.fileExists(atPath: url("draft.json").path(percentEncoded: false))
    }

    /// There is a list of photos, but it cannot be read.
    var isUnreadable: Bool {
        hasList && load() == nil
    }

    private var names: [String] {
        (try? FileManager.default.contentsOfDirectory(atPath: folder.path(percentEncoded: false))) ?? []
    }

    /// Photos on disk; a damaged list hides none of them.
    var photoCount: Int {
        names.count { $0.hasSuffix(".jpg") }
    }

    func save(_ draft: PanelPhotoDraft) throws {
        try prepareFolder()
        try JSONEncoder().encode(draft).write(to: url("draft.json"), options: .atomic)
    }

    /// A photo's name, made from its content. The instance gets it too and takes the same photo only once: a photo
    /// deleted and added again is found there by its name.
    static func name(for jpeg: Data) -> String {
        "panel-" + SHA256.hash(data: jpeg).prefix(16).map { String(format: "%02x", $0) }.joined() + ".jpg"
    }

    func add(_ jpeg: Data) throws -> String {
        try prepareFolder()
        let name = Self.name(for: jpeg)
        try jpeg.write(to: url(name), options: .atomic)
        return name
    }

    func url(_ name: String) -> URL {
        folder.appending(path: name, directoryHint: .notDirectory)
    }

    func remove(_ name: String) {
        try? FileManager.default.removeItem(at: url(name))
    }

    func discard() {
        try? FileManager.default.removeItem(at: folder)
    }

    /// Deletes photos the draft does not name (left behind when the app ended between two writes).
    func sweep(keeping draft: PanelPhotoDraft) {
        let kept = Set(draft.answers.map(\.file) + draft.waiting + ["draft.json"])
        names.filter { !kept.contains($0) }.forEach(remove)
    }

    private func prepareFolder() throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var base = Self.root
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? base.setResourceValues(values)
    }
}

extension PanelPhotoStore {
    /// Every wall of an instance with a folder on this iPhone.
    static func walls(partition: String) -> [PanelPhotoStore] {
        let base = root.appending(path: partition, directoryHint: .isDirectory)
        let folders = (try? FileManager.default.contentsOfDirectory(at: base, includingPropertiesForKeys: nil)) ?? []
        return folders.map(PanelPhotoStore.init(folder:))
    }

    /// Every wall of an instance that has a list of photos on this iPhone, whoever took them.
    static func drafts(partition: String) -> [PanelPhotoStore] {
        walls(partition: partition).filter(\.hasList)
    }

    /// Those that are surely `reader`'s: what a sign-out deletes. A list that cannot be read or names nobody is not.
    static func drafts(partition: String, of reader: PanelPhotoOwner?) -> [PanelPhotoStore] {
        guard let reader else {
            return []
        }
        return drafts(partition: partition).filter { $0.load()?.owner?.access(for: reader) == .mine }
    }

    /// `reader` is signed in: their lists carry the account and the key in use from now on, so the next sign-in, with another
    /// key, finds them, also when their page was not opened in between.
    static func signIn(_ reader: PanelPhotoOwner, partition: String) {
        guard reader.accountId != nil else {
            return
        }
        for store in drafts(partition: partition, of: reader) {
            guard var draft = store.load(), draft.owner != reader else {
                continue
            }
            draft.owner = reader
            try? store.save(draft) // not written: they are still found by the owner they had
        }
    }

    /// How many photos of `reader` wait on this iPhone for an instance's walls.
    static func photoCount(partition: String, of reader: PanelPhotoOwner?) -> Int {
        drafts(partition: partition, of: reader).reduce(0) { $0 + $1.photoCount }
    }
}
