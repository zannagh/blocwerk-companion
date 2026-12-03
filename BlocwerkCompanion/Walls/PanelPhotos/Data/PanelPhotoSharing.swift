import Foundation

/// Copies of the photos named after their panels ("Attic - Left panel.jpg"), for the share sheet and the website.
enum PanelPhotoSharing {
    static var folder: URL {
        URL.temporaryDirectory.appending(path: "panel-photos", directoryHint: .isDirectory)
    }

    static func files(for draft: PanelPhotoDraft, wallName: String, store: PanelPhotoStore) throws -> [URL] {
        removeCopies()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let wall = wallName.map { $0.isLetter || $0.isNumber ? $0 : "-" }.map(String.init).joined()
        return try draft.answers.sorted { $0.cell < $1.cell }.map { answer in
            let copy = folder.appending(path: "\(wall) - \(answer.cell.name).jpg")
            try FileManager.default.copyItem(at: store.url(answer.file), to: copy)
            return copy
        }
    }

    static func removeCopies() {
        try? FileManager.default.removeItem(at: folder)
    }
}
