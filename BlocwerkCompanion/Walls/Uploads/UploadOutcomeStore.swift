import Foundation
import Synchronization

/// The outcomes not applied yet, in one JSON file in the uploads folder. Written synchronously and atomically.
final class UploadOutcomeStore: Sendable {
    static let shared = UploadOutcomeStore()

    private let file: URL
    private let lock = Mutex(())

    init(file: URL = UploadFiles.directory.appending(path: "outcomes.json")) {
        self.file = file
    }

    func add(_ outcome: UploadOutcome) {
        lock.withLock { _ in
            var all = read()
            all.removeAll { $0.jobId == outcome.jobId }
            all.append(outcome)
            write(all)
        }
    }

    func all() -> [UploadOutcome] {
        lock.withLock { _ in read() }
    }

    func remove(_ jobId: UUID) {
        lock.withLock { _ in
            write(read().filter { $0.jobId != jobId })
        }
    }

    private func read() -> [UploadOutcome] {
        guard let data = try? Data(contentsOf: file) else {
            return []
        }
        return (try? JSONDecoder().decode([UploadOutcome].self, from: data)) ?? []
    }

    private func write(_ outcomes: [UploadOutcome]) {
        try? JSONEncoder().encode(outcomes).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
}
