import Foundation

/// `HealthMemoryState` per account of an instance, in a file kept out of backups. Signing out forgets it.
struct HealthMemory: Sendable {
    var directory = URL.applicationSupportDirectory.appending(path: "health", directoryHint: .isDirectory)

    static func partition(instance: URL, account: UUID) -> String {
        "\(WallCaches.partition(for: instance))-\(account.uuidString.lowercased())"
    }

    /// Removes what is remembered for every account of `instance`.
    func forget(instance: URL) {
        let prefix = "\(WallCaches.partition(for: instance))-"
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.lastPathComponent.hasPrefix(prefix) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    func read(_ partition: String) -> HealthMemoryState {
        guard let data = try? Data(contentsOf: file(partition)),
              let state = try? JSONDecoder().decode(HealthMemoryState.self, from: data)
        else {
            return HealthMemoryState()
        }
        return state
    }

    func update(_ partition: String, _ change: (inout HealthMemoryState) -> Void) throws {
        var state = read(partition)
        change(&state)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var url = file(partition)
        try JSONEncoder().encode(state).write(to: url, options: .atomic)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }

    private func file(_ partition: String) -> URL {
        directory.appending(path: "\(partition).json")
    }
}
