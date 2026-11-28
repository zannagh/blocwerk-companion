import Foundation

/// Where upload bodies are written: Application Support, which survives the app being suspended (a temp folder may
/// be cleared while a background upload is still waiting for a connection).
enum UploadFiles {
    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appending(path: "Uploads")
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        return base
    }

    static func newBodyFile() -> URL {
        directory.appending(path: "\(UUID().uuidString.lowercased()).multipart")
    }

    static func remove(_ file: URL) {
        try? FileManager.default.removeItem(at: file)
    }
}
