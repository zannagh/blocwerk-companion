import Foundation

/// A panel photo on this iPhone to put into a scan: the file and the panel the reader said it shows, if answered.
struct ScanPhotoSource: Equatable, Sendable {
    var url: URL
    var cell: PanelCell?

    /// The answered photos of a wall's panel photo draft first, then those not answered yet (no panel).
    static func from(_ draft: PanelPhotoDraft, store: PanelPhotoStore) -> [ScanPhotoSource] {
        draft.answers.sorted { $0.cell < $1.cell }.map { ScanPhotoSource(url: store.url($0.file), cell: $0.cell) }
            + draft.waiting.map { ScanPhotoSource(url: store.url($0), cell: nil) }
    }
}
