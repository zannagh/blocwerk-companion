import Foundation

/// `HealthSaveState` per account of an instance, in a file kept out of backups. Signing out switches off and keeps the
/// records.
struct HealthSaveMemory: Sendable {
    /// Signing out and a run that is still writing change the same file.
    private static let lock = NSLock()

    let directory: URL

    /// Throws when there is a file that cannot be read: going on without it could write again what was deleted.
    func read(_ partition: String) throws -> HealthSaveState {
        let url = file(partition)
        guard FileManager.default.fileExists(atPath: url.path) else {
            return HealthSaveState()
        }
        return try JSONDecoder().decode(HealthSaveState.self, from: Data(contentsOf: url))
    }

    func update(_ partition: String, _ change: (inout HealthSaveState) -> Void) throws {
        Self.lock.lock()
        defer { Self.lock.unlock() }
        var state = try read(partition)
        change(&state)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var url = file(partition)
        try JSONEncoder().encode(state).write(to: url, options: .atomic)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    /// Switches off for every account of an instance.
    func switchOff(instance: URL) {
        let prefix = HealthMemory.prefix(instance: instance)
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent.hasPrefix(prefix) {
            try? update(file.deletingPathExtension().lastPathComponent) { $0.switchOff() }
        }
    }

    private func file(_ partition: String) -> URL {
        directory.appending(path: "\(partition).json")
    }
}
