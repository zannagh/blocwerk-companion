import Foundation

/// Keeps the uploads across launches: a job that was sending when the app was killed must still be known when the
/// system reports its end.
protocol UploadStore: Sendable {
    func load() -> [UploadJob]
    func save(_ jobs: [UploadJob])
}

/// The jobs in one JSON file under Application Support, which the system does not purge while the app is away.
struct FileUploadStore: UploadStore {
    let file: URL

    init(file: URL = UploadFiles.directory.appending(path: "uploads.json")) {
        self.file = file
    }

    func load() -> [UploadJob] {
        guard let data = try? Data(contentsOf: file) else {
            return []
        }
        return (try? JSONDecoder().decode([UploadJob].self, from: data)) ?? []
    }

    func save(_ jobs: [UploadJob]) {
        try? JSONEncoder().encode(jobs).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
