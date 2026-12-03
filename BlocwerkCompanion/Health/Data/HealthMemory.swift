import Foundation

/// `HealthMemoryState` per instance, in a file kept out of backups.
struct HealthMemory: Sendable {
    var directory = URL.applicationSupportDirectory.appending(path: "health", directoryHint: .isDirectory)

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
