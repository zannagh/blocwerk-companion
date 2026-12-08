import Foundation

/// A panel photo on this iPhone to put into a scan: the file and the panel the reader said it shows, if answered.
struct ScanPhotoSource: Equatable, Sendable {
    var url: URL
    var cell: PanelCell?

    /// The photos kept for a wall that can go with a scan: the reader's own, and still on this device.
    static func of(_ store: PanelPhotoStore, reader: PanelPhotoOwner) -> [ScanPhotoSource] {
        guard let draft = store.load(), draft.owner?.access(for: reader) == .mine else {
            return []
        }
        return from(draft, store: store).filter { FileManager.default.fileExists(atPath: $0.url.path(percentEncoded: false)) }
    }

    /// The answered photos of a wall's panel photo draft first, then those not answered yet (no panel).
    static func from(_ draft: PanelPhotoDraft, store: PanelPhotoStore) -> [ScanPhotoSource] {
        draft.answers.sorted { $0.cell < $1.cell }.map { ScanPhotoSource(url: store.url($0.file), cell: $0.cell) }
            + draft.waiting.map { ScanPhotoSource(url: store.url($0), cell: nil) }
    }
}
