import Foundation

extension ScanViewDocument {
    /// The scan zoom of a photo: made for it, or for the original it was cropped from.
    func panel(for shown: WallPanel) -> ScanViewPanel? {
        panels.first { $0.panelId == shown.id && ($0.crop != nil || $0.photoSha == shown.sha) }
    }
}
