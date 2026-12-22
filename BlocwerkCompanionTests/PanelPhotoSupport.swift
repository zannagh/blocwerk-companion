import UIKit
@testable import Blocwerk

/// Walls, photos and a source for the panel photo tests.
enum PanelPhotoSupport {
    static let wallId = WallFixtureIDs.wide
    static let right = PanelCell(col: 1, row: 0)
    static let reader = PanelPhotoOwner(accountId: UUID(), keyTag: "a")
    static let far = PanelCell(col: 2, row: 0)

    static func sha(_ letter: String) -> String {
        String(repeating: letter, count: 64)
    }

    static func wall(_ panels: [(Int, Int, String)], photoSha: String? = nil) -> WallDocument {
        WallDocument(
            v: 1, wallId: wallId, name: "Attic/1", description: nil, angle: 0, generation: 1, photoSha: photoSha,
            panels: panels.map {
                WallDocumentPanel(id: UUID(), col: $0.0, row: $0.1, generation: 1, sha: sha($0.2), type: "image/jpeg")
            })
    }

    static func answer(_ cell: PanelCell, sha letter: String?) -> PanelPhotoAnswer {
        PanelPhotoAnswer(cell: cell, file: "\(cell.col)-\(cell.row).jpg", basedOnSha: letter.map { sha($0) })
    }

    static func jpeg(_ color: UIColor = .red) -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).image { context in
            color.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 40, height: 30))
        }.jpegData(compressionQuality: 0.9)!
    }

    /// Leaves nothing behind for the next test, whoever's it is.
    static func discardAll(partition: String) {
        try? FileManager.default.removeItem(at: PanelPhotoStore.root.appending(path: partition, directoryHint: .isDirectory))
    }

    static func store() -> PanelPhotoStore {
        PanelPhotoStore(folder: FileManager.default.temporaryDirectory.appending(path: UUID().uuidString))
    }
}
